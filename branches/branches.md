# unypkg/tree Build DAG

Left-to-right topological build tiers (green = harvested in `fresh-fruits.idx`, amber = pending).

```mermaid
flowchart LR
    classDef harvested fill:#d1fae5,stroke:#059669,color:#065f46;
    classDef pending fill:#fef3c7,stroke:#d97706,color:#92400e;
    subgraph T0["Tier 0 (1)"]
        direction TB
        linux_api_headers["linux-api-headers<br/>7.3.9-19"]:::harvested
    end
    subgraph T1["Tier 1 (1)"]
        direction TB
        glibc["glibc<br/>2.44-23"]:::harvested
    end
    subgraph T2["Tier 2 (34)"]
        direction TB
        argon2["argon2<br/>20190702-22"]:::harvested
        bc["bc<br/>7.1.0-25"]:::harvested
        bzip2["bzip2<br/>1.0.8-19"]:::harvested
        crowdsec_openresty_bouncer["crowdsec-openresty-bouncer<br/>1.2.5-13"]:::harvested
        dos2unix["dos2unix<br/>7.5.7-24"]:::harvested
        expat["expat<br/>2.11.0-22"]:::harvested
        gmp["gmp<br/>6.3.0-25"]:::harvested
        go["go<br/>1.27.5-21"]:::harvested
        gperf["gperf<br/>3.3-19"]:::harvested
        ip2location["ip2location<br/>8.7.0-24"]:::harvested
        jemalloc["jemalloc<br/>5.4.0-25"]:::harvested
        libaio["libaio<br/>0.3.113-25"]:::harvested
        libbcrypt["libbcrypt<br/>39.55ff6434-12"]:::harvested
        libexif["libexif<br/>0.6.26-23"]:::harvested
        libffi["libffi<br/>3.8.3-21"]:::harvested
        libmaxminddb["libmaxminddb<br/>1.14.1-21"]:::harvested
        libmnl["libmnl<br/>1.0.5-22"]:::harvested
        libtirpc["libtirpc<br/>1.3.8-22"]:::harvested
        liburing["liburing<br/>2.15-12"]:::harvested
        libuv["libuv<br/>1.53.0-21"]:::harvested
        libyaml["libyaml<br/>0.2.7-25"]:::harvested
        lmdb["lmdb<br/>1.0.4-21"]:::harvested
        luajit["luajit<br/>2.1.3093.b82d612f-20"]:::harvested
        lz4["lz4<br/>1.11.1-23"]:::harvested
        m4["m4<br/>1.4.21-24"]:::harvested
        nghttp2["nghttp2<br/>1.71.0-23"]:::harvested
        oniguruma["oniguruma<br/>6.9.10-24"]:::harvested
        procps["procps<br/>4.0.8-21"]:::harvested
        strace["strace<br/>7.3-21"]:::harvested
        udns["udns<br/>0.4-25"]:::harvested
        unzip["unzip<br/>6.0-24"]:::harvested
        xz["xz<br/>5.8.5-25"]:::harvested
        zip["zip<br/>3.0-22"]:::harvested
        zlib["zlib<br/>1.4-25"]:::harvested
    end
    subgraph T3["Tier 3 (15)"]
        direction TB
        cyrus_sasl["cyrus-sasl<br/>2.1.28-14"]:::harvested
        flex["flex<br/>2.7.21-19"]:::harvested
        libnftnl["libnftnl<br/>1.3.2-12"]:::harvested
        libnsl["libnsl<br/>2.0.1-13"]:::harvested
        libpng["libpng<br/>1.6.59-17"]:::harvested
        libunistring["libunistring<br/>1.5-9"]:::harvested
        mpfr["mpfr<br/>4.2.2-17"]:::harvested
        openssl["openssl<br/>4.1.1-16"]:::harvested
        pcre2["pcre2<br/>10.50-11"]:::harvested
        rclone["rclone<br/>1.76.1-11"]:::harvested
        sqlite["sqlite<br/>3.55.0-16"]:::harvested
        tcl["tcl<br/>9.1.0-16"]:::harvested
        util_linux["util-linux<br/>2.42.4-15"]:::harvested
        yq["yq<br/>4.55.1-11"]:::harvested
        zstd["zstd<br/>1.6.0-19"]:::harvested
    end
    subgraph T4["Tier 4 (10)"]
        direction TB
        binutils["binutils<br/>2.47-10"]:::harvested
        expect["expect<br/>6.0a2.220.f3d4402-7"]:::harvested
        freetype["freetype<br/>2.15.0-9"]:::harvested
        libidn2["libidn2<br/>2.3.8-11"]:::harvested
        mpc["mpc<br/>1.4.1-9"]:::harvested
        nftables["nftables<br/>1.1.7-10"]:::harvested
        openresty["openresty<br/>1.31.9.1-9"]:::harvested
        python["python<br/>3.15.3-11"]:::harvested
        rsync["rsync<br/>3.5.2-12"]:::harvested
        ruby["ruby<br/>4.0.10-10"]:::harvested
    end
    subgraph T5["Tier 5 (10)"]
        direction TB
        dejagnu["dejagnu<br/>1.6.3-7"]:::harvested
        gcc["gcc<br/>16.2.0-12"]:::harvested
        gdb["gdb<br/>18.1-5"]:::harvested
        icu["icu<br/>77.1-11"]:::harvested
        libinjection["libinjection<br/>4.0.3-10"]:::harvested
        libpsl["libpsl<br/>0.23.3-10"]:::harvested
        libxml2["libxml2<br/>2.15.4-9"]:::harvested
        mercurial["mercurial<br/>7.2.6-5"]:::harvested
        re2c["re2c<br/>4.6-11"]:::harvested
        yasm["yasm<br/>1.3.0-11"]:::harvested
    end
    subgraph T6["Tier 6 (9)"]
        direction TB
        boost["boost<br/>1.93.0-6"]:::harvested
        gettext["gettext<br/>1.0-8"]:::harvested
        less["less<br/>714-6"]:::harvested
        libarchive["libarchive<br/>3.8.11-7"]:::harvested
        libtool["libtool<br/>2.6.2-6"]:::harvested
        libxslt["libxslt<br/>1.1.45-5"]:::harvested
        ninja["ninja<br/>1.13.2-7"]:::harvested
        pkgconf["pkgconf<br/>3.0.11-7"]:::harvested
        postfix["postfix<br/>3.11.8-6"]:::harvested
    end
    subgraph T7["Tier 7 (4)"]
        direction TB
        bison["bison<br/>3.8.2-7"]:::harvested
        perl["perl<br/>5.44.0-9"]:::harvested
        postgresql["postgresql<br/>19.0-6"]:::harvested
        xorg["xorg<br/>2.44-18"]:::harvested
    end
    subgraph T8["Tier 8 (2)"]
        direction TB
        autoconf["autoconf<br/>2.73-6"]:::harvested
        texinfo["texinfo<br/>7.3-7"]:::harvested
    end
    subgraph T9["Tier 9 (1)"]
        direction TB
        automake["automake<br/>1.20-4"]:::harvested
    end
    subgraph T10["Tier 10 (2)"]
        direction TB
        curl["curl<br/>8.24.0-11"]:::harvested
        fontconfig["fontconfig<br/>2.18.4-5"]:::harvested
    end
    subgraph T11["Tier 11 (4)"]
        direction TB
        cmake["cmake<br/>4.5.1-16"]:::harvested
        dovecot["dovecot<br/>2.4.5-5"]:::harvested
        elfutils["elfutils<br/>0.197-11"]:::harvested
        git["git<br/>2.56.1-18"]:::harvested
    end
    subgraph T12["Tier 12 (12)"]
        direction TB
        abseil_cpp["abseil-cpp<br/>20260817.0-3"]:::harvested
        boringssl["boringssl<br/>10831.7f17238-13"]:::harvested
        brotli["brotli<br/>1.2.1-5"]:::harvested
        crowdsec_firewall_bouncer["crowdsec-firewall-bouncer<br/>0.0.38-3"]:::harvested
        fmt["fmt<br/>12.2.1-5"]:::harvested
        libbpf["libbpf<br/>1.8.0-5"]:::harvested
        libevent["libevent<br/>2.2.2.alpha-11"]:::harvested
        libjpeg_turbo["libjpeg-turbo<br/>3.2.1-13"]:::harvested
        libzip["libzip<br/>1.12.1-5"]:::harvested
        rust["rust<br/>1.100.1-6"]:::harvested
        snappy["snappy<br/>1.3.1-3"]:::harvested
        yajl["yajl<br/>2.1.0-5"]:::harvested
    end
    subgraph T13["Tier 13 (5)"]
        direction TB
        libtiff["libtiff<br/>4.7.2-12"]:::harvested
        openlitespeed["openlitespeed<br/>1.9.6-6"]:::harvested
        re2["re2<br/>2026.12.08-5"]:::harvested
        rsign2["rsign2<br/>0.7.0-8"]:::harvested
        systemd["systemd<br/>262.2-12"]:::harvested
    end
    subgraph T14["Tier 14 (5)"]
        direction TB
        crowdsec["crowdsec<br/>1.8.3-8"]:::harvested
        libwebp["libwebp<br/>1.6.0-12"]:::harvested
        mariadb["mariadb<br/>12.3.4-14"]:::harvested
        netpbm["netpbm<br/>10.86.51-15"]:::harvested
        valkey["valkey<br/>9.2.2-11"]:::harvested
    end
    subgraph T15["Tier 15 (4)"]
        direction TB
        ghostscript["ghostscript<br/>10.08.1-12"]:::harvested
        groff["groff<br/>1.25.0-4"]:::harvested
        imagemagick["imagemagick<br/>7.1.2.38-13"]:::harvested
        libgd["libgd<br/>2.3.3-13"]:::harvested
    end
    subgraph T16["Tier 16 (2)"]
        direction TB
        openldap["openldap<br/>2.7.2-5"]:::harvested
        php["php<br/>8.6.1-1"]:::harvested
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
    T12 --> T13
    T13 --> T14
    T14 --> T15
    T15 --> T16
```
