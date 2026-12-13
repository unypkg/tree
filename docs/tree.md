# unypkg/tree Build DAG

Left-to-right topological build tiers (green = harvested in `fresh-fruits.idx`, amber = pending).

```mermaid
flowchart LR
    classDef harvested fill:#d1fae5,stroke:#059669,color:#065f46;
    classDef pending fill:#fef3c7,stroke:#d97706,color:#92400e;
    subgraph T0["Tier 0 (1)"]
        direction TB
        linux_api_headers["linux-api-headers<br/>7.3.8-2"]:::harvested
    end
    subgraph T1["Tier 1 (1)"]
        direction TB
        glibc["glibc<br/>2.44-3"]:::harvested
    end
    subgraph T2["Tier 2 (37)"]
        direction TB
        argon2["argon2<br/>20190702-3"]:::harvested
        bc["bc<br/>7.1.0-3"]:::harvested
        bzip2["bzip2<br/>1.0.8-3"]:::harvested
        crowdsec_openresty_bouncer["crowdsec-openresty-bouncer<br/>1.2.5-2"]:::harvested
        dos2unix["dos2unix<br/>7.5.7-3"]:::harvested
        expat["expat<br/>2.11.0-3"]:::harvested
        gmp["gmp<br/>6.3.0-3"]:::harvested
        go["go<br/>1.27.5-2"]:::harvested
        gperf["gperf<br/>3.3-3"]:::harvested
        ip2location["ip2location<br/>8.7.0-3"]:::harvested
        jemalloc["jemalloc<br/>5.4.0-3"]:::harvested
        libaio["libaio<br/>0.3.113-3"]:::harvested
        libbcrypt["libbcrypt<br/>55ff6434-2"]:::harvested
        libexif["libexif<br/>0.6.26-3"]:::harvested
        libffi["libffi<br/>3.8.3-3"]:::harvested
        libmaxminddb["libmaxminddb<br/>1.14.1-3"]:::harvested
        libmnl["libmnl<br/>1.0.5-2"]:::harvested
        libpng["libpng<br/>1.6.59-3"]:::harvested
        libtirpc["libtirpc<br/>1.3.8-3"]:::harvested
        liburing["liburing<br/>2.15-2"]:::harvested
        libuv["libuv<br/>1.53.0-3"]:::harvested
        libyaml["libyaml<br/>0.2.7-3"]:::harvested
        lmdb["lmdb<br/>1.0.4-3"]:::harvested
        luajit["luajit<br/>2.1.b82d612f-1"]:::harvested
        lz4["lz4<br/>1.11.1-3"]:::harvested
        m4["m4<br/>1.4.21-4"]:::harvested
        nghttp2["nghttp2<br/>1.71.0-3"]:::harvested
        oniguruma["oniguruma<br/>6.9.10-3"]:::harvested
        procps["procps<br/>4.0.8-2"]:::harvested
        sqlite["sqlite<br/>3.55.0-2"]:::harvested
        strace["strace<br/>7.3-3"]:::harvested
        udns["udns<br/>0.4-3"]:::harvested
        unzip["unzip<br/>6.0-3"]:::harvested
        util_linux["util-linux<br/>2.42.4-3"]:::harvested
        xz["xz<br/>5.8.5-3"]:::harvested
        zip["zip<br/>3.0-3"]:::harvested
        zlib["zlib<br/>1.4-3"]:::harvested
    end
    subgraph T3["Tier 3 (13)"]
        direction TB
        cyrus_sasl["cyrus-sasl<br/>2.1.28-3"]:::harvested
        flex["flex<br/>2.7.20-1"]:::harvested
        freetype["freetype<br/>2.15.0-2"]:::harvested
        libnftnl["libnftnl<br/>1.3.2-1"]:::harvested
        libnsl["libnsl<br/>2.0.1-2"]:::harvested
        libunistring["libunistring<br/>1.5-2"]:::harvested
        mpfr["mpfr<br/>4.2.2-2"]:::harvested
        openssl["openssl<br/>4.1.1-2"]:::harvested
        pcre2["pcre2<br/>10.49-2"]:::harvested
        rclone["rclone<br/>1.76.1-1"]:::harvested
        tcl["tcl<br/>9.1.0-2"]:::harvested
        yq["yq<br/>4.55.1-1"]:::harvested
        zstd["zstd<br/>1.6.0-5"]:::harvested
    end
    subgraph T4["Tier 4 (9)"]
        direction TB
        binutils["binutils<br/>2.47-1"]:::harvested
        expect["expect<br/>6.0a2.f3d4402-1"]:::harvested
        libidn2["libidn2<br/>2.3.8-1"]:::harvested
        mpc["mpc<br/>1.4.1-1"]:::harvested
        nftables["nftables<br/>1.1.7-1"]:::harvested
        openresty["openresty<br/>1.31.9.1-2"]:::harvested
        python["python<br/>3.15.3-2"]:::harvested
        rsync["rsync<br/>3.5.2-3"]:::harvested
        ruby["ruby<br/>4.0.10-1"]:::harvested
    end
    subgraph T5["Tier 5 (10)"]
        direction TB
        dejagnu["dejagnu<br/>1.6.3-1"]:::harvested
        gcc["gcc<br/>16.2.0-1"]:::harvested
        gdb["gdb<br/>18.1-1"]:::harvested
        icu["icu<br/>77.1-2"]:::harvested
        libinjection["libinjection<br/>4.0.3-1"]:::harvested
        libpsl["libpsl<br/>0.23.3-2"]:::harvested
        libxml2["libxml2<br/>2.15.4-2"]:::harvested
        mercurial["mercurial<br/>7.2.6-1"]:::harvested
        re2c["re2c<br/>4.6-2"]:::harvested
        yasm["yasm<br/>1.3.0-2"]:::harvested
    end
    subgraph T6["Tier 6 (10)"]
        direction TB
        boost["boost<br/>1.93.0-1"]:::harvested
        curl["curl<br/>8.24.0-1"]:::harvested
        gettext["gettext<br/>1.0-1"]:::harvested
        less["less<br/>714-1"]:::harvested
        libarchive["libarchive<br/>3.8.11-1"]:::harvested
        libtool["libtool<br/>2.6.2-1"]:::harvested
        libxslt["libxslt<br/>1.1.45-1"]:::harvested
        ninja["ninja<br/>1.13.2-1"]:::harvested
        pkgconf["pkgconf<br/>3.0.11-1"]:::harvested
        postfix["postfix<br/>3.11.8-1"]:::harvested
    end
    subgraph T7["Tier 7 (7)"]
        direction TB
        bison["bison<br/>3.8.2-1"]:::harvested
        cmake["cmake<br/>4.5.1-2"]:::harvested
        elfutils["elfutils<br/>0.197-1"]:::harvested
        git["git<br/>2.56.1-2"]:::harvested
        perl["perl<br/>5.44.0-1"]:::harvested
        postgresql["postgresql<br/>19.0-1"]:::harvested
        xorg["xorg<br/>2.44-4"]:::harvested
    end
    subgraph T8["Tier 8 (14)"]
        direction TB
        abseil_cpp["abseil-cpp<br/>20260817.0-1"]:::harvested
        autoconf["autoconf<br/>2.73-1"]:::harvested
        boringssl["boringssl<br/>9e0865b-1"]:::harvested
        brotli["brotli<br/>1.2.1-1"]:::harvested
        crowdsec_firewall_bouncer["crowdsec-firewall-bouncer<br/>0.0.38-1"]:::harvested
        fmt["fmt<br/>12.2.1-1"]:::harvested
        libbpf["libbpf<br/>1.8.0-1"]:::harvested
        libevent["libevent<br/>2.2.2-alpha-1"]:::harvested
        libjpeg_turbo["libjpeg-turbo<br/>3.2.1-1"]:::harvested
        libzip["libzip<br/>1.12.1-1"]:::harvested
        rust["rust<br/>1.100.1-1"]:::harvested
        snappy["snappy<br/>1.3.1-1"]:::harvested
        texinfo["texinfo<br/>7.3-1"]:::harvested
        yajl["yajl<br/>2.1.0-1"]:::harvested
    end
    subgraph T9["Tier 9 (6)"]
        direction TB
        automake["automake<br/>1.20-1"]:::harvested
        libtiff["libtiff<br/>4.7.2-1"]:::harvested
        openlitespeed["openlitespeed<br/>1.9.6-1"]:::harvested
        re2["re2<br/>2026.12.08-1"]:::harvested
        rsign2["rsign2<br/>0.7.0-2"]:::harvested
        systemd["systemd<br/>262.2-1"]:::harvested
    end
    subgraph T10["Tier 10 (7)"]
        direction TB
        crowdsec["crowdsec<br/>1.8.3-1"]:::harvested
        dovecot["dovecot<br/>2.4.5-1"]:::harvested
        fontconfig["fontconfig<br/>2.18.4-1"]:::harvested
        libwebp["libwebp<br/>1.6.0-1"]:::harvested
        mariadb["mariadb<br/>12.3.4-3"]:::harvested
        netpbm["netpbm<br/>10.86.51-3"]:::harvested
        valkey["valkey<br/>9.2.2-1"]:::harvested
    end
    subgraph T11["Tier 11 (4)"]
        direction TB
        ghostscript["ghostscript<br/>10.08.0-1"]:::harvested
        groff["groff<br/>1.25.0-1"]:::harvested
        imagemagick["imagemagick<br/>7.1.2.37-1"]:::harvested
        libgd["libgd<br/>2.3.3-1"]:::harvested
    end
    subgraph T12["Tier 12 (2)"]
        direction TB
        openldap["openldap<br/>2.7.2-1"]:::harvested
        php["php<br/>8.6.0-7"]:::harvested
    end
    T0 --> T1
    T1 --> T2
    T2 --> T3
    T3 --> T4
    T4 --> T5
    T5 --> T6
    T6 --> T7
    T7 --> T8
    T8 --> T9
    T9 --> T10
    T10 --> T11
    T11 --> T12
```
