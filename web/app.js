(() => {
  "use strict";

  const STATUS_COLORS = {
    up_to_date: { bg: "#14261c", border: "#22c55e", text: "#dcfce7" },
    in_flight:  { bg: "#0f2433", border: "#38bdf8", text: "#e0f2fe" },
    ready:      { bg: "#2b210e", border: "#f59e0b", text: "#fef3c7" },
    failed:     { bg: "#2d1416", border: "#ef4444", text: "#fee2e2" },
    blocked:    { bg: "#1a222c", border: "#64748b", text: "#cbd5e1" },
  };

  const state = {
    data: null,
    pkgMap: new Map(),
    mode: null,
    focusPkg: null,
    selectedPkg: null,
    tableFilter: "all",
    cy: null,
    timer: null,
  };

  const el = (id) => document.getElementById(id);

  function fmtRelative(iso) {
    if (!iso) return "unknown";
    const ms = Date.now() - Date.parse(iso);
    if (!Number.isFinite(ms)) return iso;
    const s = Math.max(0, Math.floor(ms / 1000));
    if (s < 60) return `${s}s ago`;
    const m = Math.floor(s / 60);
    if (m < 60) return `${m}m ago`;
    const h = Math.floor(m / 60);
    if (h < 48) return `${h}h ago`;
    return `${Math.floor(h / 24)}d ago`;
  }

  function showError(msg) {
    const box = el("error-box");
    box.textContent = msg;
    box.classList.remove("hidden");
    el("graph-pane").classList.add("hidden");
    el("table-pane").classList.add("hidden");
    el("inspector").classList.add("hidden");
  }

  function hideError() {
    el("error-box").classList.add("hidden");
  }

  function setBanner(msg) {
    const b = el("banner");
    if (!msg) {
      b.classList.add("hidden");
      b.textContent = "";
    } else {
      b.textContent = msg;
      b.classList.remove("hidden");
    }
  }

  function readHashPkg() {
    const m = (window.location.hash || "").match(/pkg=([^&]+)/);
    return m ? decodeURIComponent(m[1]) : null;
  }

  function writeHashPkg(name) {
    if (name) {
      window.history.replaceState(null, "", `#pkg=${encodeURIComponent(name)}`);
    } else if (window.location.hash) {
      window.history.replaceState(null, "", window.location.pathname + window.location.search);
    }
  }

  function updateHeader(data) {
    const s = data.summary || {};
    el("cnt-up_to_date").textContent = s.up_to_date ?? 0;
    el("cnt-in_flight").textContent = s.in_flight ?? 0;
    el("cnt-ready").textContent = s.ready ?? 0;
    el("cnt-failed").textContent = s.failed ?? 0;
    el("cnt-blocked").textContent = s.blocked ?? 0;
    el("cnt-total").textContent = s.total ?? (data.packages ? data.packages.length : 0);

    el("dry-run-badge").classList.toggle("hidden", !data.dry_run);
    const upd = el("updated-at");
    upd.textContent = `${fmtRelative(data.generated_at)} (${(data.generated_at || "").replace("T", " ").replace("Z", " UTC")})`;
    upd.title = `Snapshot ${data.generated_at || ""} · commit ${(data.head_sha || "").slice(0, 7)}`;

    const dl = el("pkg-datalist");
    dl.innerHTML = "";
    const frag = document.createDocumentFragment();
    for (const p of data.packages) {
      const opt = document.createElement("option");
      opt.value = p.name;
      frag.appendChild(opt);
    }
    dl.appendChild(frag);
  }

  function collectCone(seed) {
    const set = new Set([seed]);
    const upStack = [seed];
    while (upStack.length) {
      const cur = state.pkgMap.get(upStack.pop());
      if (!cur) continue;
      for (const d of cur.bdeps || []) {
        if (!set.has(d) && state.pkgMap.has(d)) {
          set.add(d);
          upStack.push(d);
        }
      }
    }
    const downStack = [seed];
    while (downStack.length) {
      const cur = state.pkgMap.get(downStack.pop());
      if (!cur) continue;
      for (const d of cur.rdeps || []) {
        if (!set.has(d) && state.pkgMap.has(d)) {
          set.add(d);
          downStack.push(d);
        }
      }
    }
    return set;
  }

  function subsetForMode(mode) {
    const pkgs = state.data.packages;
    if (mode === "active") {
      const active = pkgs.filter((p) => p.status !== "up_to_date");
      if (!active.length) return { nodes: new Set(), empty: true };
      const set = new Set();
      for (const p of active) {
        set.add(p.name);
        for (const d of p.bdeps || []) {
          if (state.pkgMap.has(d)) set.add(d);
        }
      }
      return { nodes: set, empty: false };
    }
    if (mode === "focus") {
      const target = state.focusPkg && state.pkgMap.has(state.focusPkg) ? state.focusPkg : null;
      if (!target) return { nodes: new Set(), empty: true };
      return { nodes: collectCone(target), empty: false };
    }
    return { nodes: new Set(pkgs.map((p) => p.name)), empty: false };
  }

  function buildElements(nodeSet) {
    const elements = [];
    for (const name of nodeSet) {
      const p = state.pkgMap.get(name);
      if (!p) continue;
      elements.push({
        data: {
          id: name,
          label: name,
          status: p.status,
          priority: p.priority,
          dispatched: Boolean(p.dispatched_now),
        },
      });
    }
    for (const name of nodeSet) {
      const p = state.pkgMap.get(name);
      if (!p) continue;
      for (const dep of p.bdeps || []) {
        if (nodeSet.has(dep)) {
          elements.push({
            data: { id: `${dep}->${name}`, source: dep, target: name },
          });
        }
      }
    }
    return elements;
  }

  function renderGraph(nodeSet) {
    const container = el("cy");
    const empty = el("graph-empty");
    empty.classList.add("hidden");

    if (state.cy) {
      state.cy.destroy();
      state.cy = null;
    }

    if (typeof cytoscape === "undefined") {
      showError("Failed to load Cytoscape.js from CDN.");
      return;
    }

    const elements = buildElements(nodeSet);
    const cy = cytoscape({
      container,
      elements,
      wheelSensitivity: 0.25,
      style: [
        {
          selector: "node",
          style: {
            shape: "round-rectangle",
            label: "data(label)",
            "font-family": "ui-monospace, SFMono-Regular, Menlo, Consolas, monospace",
            "font-size": 11,
            color: (n) => (STATUS_COLORS[n.data("status")] || STATUS_COLORS.blocked).text,
            "background-color": (n) => (STATUS_COLORS[n.data("status")] || STATUS_COLORS.blocked).bg,
            "border-color": (n) => (STATUS_COLORS[n.data("status")] || STATUS_COLORS.blocked).border,
            "border-width": (n) => (n.data("status") === "in_flight" || n.data("dispatched") ? 2.5 : 1.5),
            "text-valign": "center",
            "text-halign": "center",
            width: (n) => Math.max(76, n.data("label").length * 7.6 + 20),
            height: 28,
            padding: 4,
          },
        },
        {
          selector: "edge",
          style: {
            width: 1.2,
            "line-color": "#334155",
            "target-arrow-color": "#334155",
            "target-arrow-shape": "triangle",
            "arrow-scale": 0.7,
            "curve-style": "taxi",
            "taxi-direction": "downward",
          },
        },
        {
          selector: ".dimmed",
          style: { opacity: 0.14 },
        },
        {
          selector: ".highlighted",
          style: { "border-width": 3, "line-color": "#38bdf8", "target-arrow-color": "#38bdf8", opacity: 1 },
        },
        {
          selector: "node:selected",
          style: { "border-color": "#ffffff", "border-width": 3 },
        },
      ],
      layout: {
        name: typeof cytoscapeElk !== "undefined" || cyHasElk() ? "elk" : "breadthfirst",
        elk: {
          algorithm: "layered",
          "elk.direction": "DOWN",
          "elk.edgeRouting": "ORTHOGONAL",
          "elk.spacing.nodeNode": 24,
          "elk.layered.spacing.nodeNodeBetweenLayers": 48,
        },
        fit: true,
        padding: 36,
      },
    });

    cy.on("tap", "node", (evt) => {
      const name = evt.target.id();
      selectPackage(name);
    });

    cy.on("tap", (evt) => {
      if (evt.target === cy) {
        resetHighlight();
      }
    });

    state.cy = cy;
    if (state.selectedPkg && cy.$id(state.selectedPkg).nonempty()) {
      highlightNode(state.selectedPkg);
    }
  }

  function cyHasElk() {
    try {
      return Boolean(window.cytoscapeElk);
    } catch {
      return false;
    }
  }

  function highlightNode(name) {
    if (!state.cy) return;
    const cy = state.cy;
    cy.elements().removeClass("dimmed highlighted");
    const node = cy.$id(name);
    if (node.empty()) return;
    const keep = node.union(node.predecessors()).union(node.successors());
    cy.elements().difference(keep).addClass("dimmed");
    keep.addClass("highlighted");
  }

  function resetHighlight() {
    if (state.cy) {
      state.cy.elements().removeClass("dimmed highlighted");
    }
    state.selectedPkg = null;
    el("inspector").classList.add("hidden");
  }

  function renderChipList(container, names, extraClass) {
    container.innerHTML = "";
    if (!names || !names.length) {
      const span = document.createElement("span");
      span.className = "muted";
      span.textContent = "none";
      container.appendChild(span);
      return;
    }
    const frag = document.createDocumentFragment();
    for (const n of names) {
      const btn = document.createElement("button");
      btn.type = "button";
      btn.className = extraClass ? `chip ${extraClass}` : "chip";
      btn.textContent = n;
      btn.addEventListener("click", () => selectPackage(n));
      frag.appendChild(btn);
    }
    container.appendChild(frag);
  }

  function selectPackage(name) {
    const p = state.pkgMap.get(name);
    if (!p) return;
    state.selectedPkg = name;

    el("insp-name").textContent = p.name;
    const st = el("insp-status");
    st.textContent = p.status.replace("_", " ");
    st.className = `status-pill st-${p.status}`;

    el("insp-desired").textContent = p.desired_ver || "—";
    el("insp-built").textContent = p.built_ver || "—";
    el("insp-priority").textContent = `${p.priority} downstream`;

    const runEl = el("insp-run");
    if (p.run_url) {
      runEl.href = p.run_url;
      runEl.classList.remove("hidden");
    } else {
      runEl.classList.add("hidden");
    }

    const blockWrap = el("insp-blocking-wrap");
    if (p.blocking_deps && p.blocking_deps.length) {
      blockWrap.classList.remove("hidden");
      renderChipList(el("insp-blocking"), p.blocking_deps, "chip-blocking");
    } else {
      blockWrap.classList.add("hidden");
    }

    el("insp-bdeps-cnt").textContent = (p.bdeps || []).length;
    renderChipList(el("insp-bdeps"), p.bdeps, "");
    el("insp-rdeps-cnt").textContent = (p.rdeps || []).length;
    renderChipList(el("insp-rdeps"), p.rdeps, "");

    el("inspector").classList.remove("hidden");
    if (state.cy && state.cy.$id(name).nonempty()) {
      highlightNode(name);
    }
  }

  function renderTable() {
    const q = (el("table-search").value || "").trim().toLowerCase();
    const stFilter = el("table-status").value || "all";
    const rows = state.data.packages.filter((p) => {
      if (stFilter !== "all" && p.status !== stFilter) return false;
      if (!q) return true;
      return (
        p.name.toLowerCase().includes(q) ||
        (p.blocking_deps || []).some((d) => d.toLowerCase().includes(q)) ||
        (p.desired_ver || "").toLowerCase().includes(q)
      );
    });
    rows.sort((a, b) => (b.priority - a.priority) || a.name.localeCompare(b.name));

    el("table-count").textContent = `${rows.length} of ${state.data.packages.length} packages`;
    const body = el("table-body");
    body.innerHTML = "";
    const frag = document.createDocumentFragment();
    for (const p of rows) {
      const tr = document.createElement("tr");
      const tdName = document.createElement("td");
      const btn = document.createElement("button");
      btn.type = "button";
      btn.className = "pkg-link";
      btn.textContent = p.name;
      btn.addEventListener("click", () => selectPackage(p.name));
      tdName.appendChild(btn);

      const tdSt = document.createElement("td");
      const pill = document.createElement("span");
      pill.className = `status-pill st-${p.status}`;
      pill.textContent = p.status.replace("_", " ");
      tdSt.appendChild(pill);

      const tdDes = document.createElement("td");
      tdDes.textContent = p.desired_ver || "—";

      const tdBlt = document.createElement("td");
      tdBlt.textContent = p.built_ver || "—";

      const tdPri = document.createElement("td");
      tdPri.className = "num";
      tdPri.textContent = String(p.priority);

      const tdBlk = document.createElement("td");
      tdBlk.textContent = (p.blocking_deps || []).join(", ") || "—";

      const tdRun = document.createElement("td");
      if (p.run_url) {
        const a = document.createElement("a");
        a.className = "run-link";
        a.href = p.run_url;
        a.target = "_blank";
        a.rel = "noopener";
        a.textContent = `#${p.run_id}`;
        tdRun.appendChild(a);
      } else {
        tdRun.textContent = "—";
      }

      tr.append(tdName, tdSt, tdDes, tdBlt, tdPri, tdBlk, tdRun);
      frag.appendChild(tr);
    }
    body.appendChild(frag);
  }

  function switchMode(mode, opts = {}) {
    state.mode = mode;
    for (const tab of document.querySelectorAll(".tab")) {
      tab.classList.toggle("active", tab.dataset.mode === mode);
    }
    setBanner("");

    const isTable = mode === "table";
    el("graph-pane").classList.toggle("hidden", isTable);
    el("table-pane").classList.toggle("hidden", !isTable);
    el("graph-controls").classList.toggle("hidden", isTable);

    if (isTable) {
      renderTable();
      return;
    }

    const { nodes, empty } = subsetForMode(mode);
    const emptyEl = el("graph-empty");
    if (empty) {
      if (state.cy) {
        state.cy.destroy();
        state.cy = null;
      }
      emptyEl.innerHTML = "";
      const p = document.createElement("div");
      p.textContent =
        mode === "active"
          ? "All packages are up-to-date."
          : "Enter a package name above to focus its dependency cone.";
      emptyEl.appendChild(p);
      emptyEl.classList.remove("hidden");
      return;
    }

    if (mode === "full" && nodes.size > 1500 && !opts.confirmed) {
      const ok = window.confirm(
        `Full Tree has ${nodes.size} nodes, which may be slow to lay out. Continue? (Recommended: Active Build or Focus mode.)`
      );
      if (!ok) {
        switchMode("active");
        return;
      }
    }

    if (mode === "active") {
      setBanner(`Active Build: ${nodes.size} nodes (non-up-to-date + direct satisfied anchors)`);
    } else if (mode === "focus" && state.focusPkg) {
      setBanner(`Focus: ${state.focusPkg} (${nodes.size} nodes in upstream + downstream cone)`);
    }
    renderGraph(nodes);
  }

  async function loadStatus() {
    try {
      const res = await fetch(`./status.json?t=${Date.now()}`, { cache: "no-store" });
      if (!res.ok) throw new Error(`HTTP ${res.status} fetching status.json`);
      const data = await res.json();
      if (!data || !Array.isArray(data.packages)) {
        throw new Error("Invalid status.json: missing packages array");
      }
      state.data = data;
      state.pkgMap = new Map(data.packages.map((p) => [p.name, p]));
      hideError();
      updateHeader(data);

      const hashPkg = readHashPkg();
      if (!state.mode) {
        if (hashPkg && state.pkgMap.has(hashPkg)) {
          state.focusPkg = hashPkg;
          el("focus-input").value = hashPkg;
          switchMode("focus");
          selectPackage(hashPkg);
        } else {
          const hasActive = data.packages.some((p) => p.status !== "up_to_date");
          if (hasActive) {
            switchMode("active");
          } else if (data.packages.length <= 500) {
            switchMode("full");
          } else {
            switchMode("active");
          }
        }
      } else {
        switchMode(state.mode, { confirmed: true });
      }
    } catch (err) {
      showError(`Could not load DAG status: ${err.message || err}`);
    }
  }

  function wireEvents() {
    for (const tab of document.querySelectorAll(".tab")) {
      tab.addEventListener("click", () => switchMode(tab.dataset.mode));
    }

    for (const c of document.querySelectorAll(".counter")) {
      c.addEventListener("click", () => {
        const f = c.dataset.filter || "all";
        el("table-status").value = f;
        switchMode("table");
      });
    }

    const doFocus = () => {
      const val = (el("focus-input").value || "").trim();
      if (!val || !state.pkgMap.has(val)) return;
      state.focusPkg = val;
      writeHashPkg(val);
      switchMode("focus");
      selectPackage(val);
    };
    el("focus-btn").addEventListener("click", doFocus);
    el("focus-input").addEventListener("keydown", (e) => {
      if (e.key === "Enter") doFocus();
    });

    el("zoom-in").addEventListener("click", () => {
      if (state.cy) state.cy.zoom(state.cy.zoom() * 1.25);
    });
    el("zoom-out").addEventListener("click", () => {
      if (state.cy) state.cy.zoom(state.cy.zoom() * 0.8);
    });
    el("fit-btn").addEventListener("click", () => {
      if (state.cy) state.cy.fit(undefined, 36);
    });
    el("reset-btn").addEventListener("click", () => {
      writeHashPkg(null);
      resetHighlight();
    });

    el("insp-close").addEventListener("click", resetHighlight);
    el("insp-focus").addEventListener("click", () => {
      if (!state.selectedPkg) return;
      state.focusPkg = state.selectedPkg;
      el("focus-input").value = state.selectedPkg;
      writeHashPkg(state.selectedPkg);
      switchMode("focus");
    });

    el("table-search").addEventListener("input", renderTable);
    el("table-status").addEventListener("change", renderTable);

    el("auto-refresh").addEventListener("change", (e) => {
      if (state.timer) {
        clearInterval(state.timer);
        state.timer = null;
      }
      if (e.target.checked) {
        state.timer = setInterval(loadStatus, 30000);
      }
    });
  }

  document.addEventListener("DOMContentLoaded", () => {
    wireEvents();
    loadStatus();
  });
})();
