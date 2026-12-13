#!/usr/bin/env bash
# shellcheck disable=SC2034,SC2154

pkgname="nftables"
pkggit="https://git.netfilter.org/nftables refs/tags/*"
tag_filter="v[0-9.]+$"
gitdepth="--depth=1"

uny_bdeps=("glibc" "linux-api-headers" "libmnl" "libnftnl" "gmp" "readline")

pkg_build() {
    sh autogen.sh

    ./configure \
        --prefix=/uny/pkg/"$pkgname"/"$pkgver" \
        --with-cli=readline \
        --disable-man-doc

    make -j"$(nproc)"
    make -j"$(nproc)" install

    mkdir -p /uny/pkg/"$pkgname"/"$pkgver"/etc
    tee /uny/pkg/"$pkgname"/"$pkgver"/etc/uny-nftables.service <<EOF
[Unit]
Description=nftables
Documentation=man:nft(8) http://wiki.nftables.org
Wants=network-pre.target
Before=network-pre.target shutdown.target
Conflicts=shutdown.target
DefaultDependencies=no

[Service]
Type=oneshot
RemainAfterExit=yes
StandardInput=null
ProtectSystem=full
ProtectHome=true
ExecStart=/uny/pkg/$pkgname/$pkgver/sbin/nft -f /uny/etc/nftables.conf
ExecReload=/uny/pkg/$pkgname/$pkgver/sbin/nft -f /uny/etc/nftables.conf
ExecStop=/uny/pkg/$pkgname/$pkgver/sbin/nft flush ruleset

[Install]
WantedBy=sysinit.target
Alias=nftables.service nft.service
EOF

    tee /uny/pkg/"$pkgname"/"$pkgver"/etc/nftables.conf <<EOF
#!/usr/sbin/nft -f

flush ruleset

table inet filter {
        chain input {
                type filter hook input priority filter;
        }
        chain forward {
                type filter hook forward priority filter;
        }
        chain output {
                type filter hook output priority filter;
        }
}
EOF

    ####################################################
}
