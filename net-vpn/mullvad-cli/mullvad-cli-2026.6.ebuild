# Copyright 2026 Gentoo Authors
# Distributed under the terms of the GNU General Public License v2

EAPI=8

CRATES=""

declare -A GIT_CRATES=(
	[udp-over-tcp]='https://github.com/mullvad/udp-over-tcp;5c6d8f44a5aa12ed9bb4ae51dd17e5e22e5ec303'
)

RUST_MIN_VER="1.95.0"

inherit cargo

DESCRIPTION="Mullvad VPN daemon and CLI client (headless, no desktop app)"
HOMEPAGE="https://github.com/mullvad/mullvadvpn-app https://mullvad.net/"

BINARIES_COMMIT="aa4180585db14327669f7ebe1af7f7a2d17e15ba"
BINARIES_DIST="mullvadvpn-app-binaries-${BINARIES_COMMIT:0:8}.tar.gz"

SRC_URI="
	https://github.com/mullvad/mullvadvpn-app/archive/refs/tags/${PV}.tar.gz -> mullvadvpn-app-${PV}.tar.gz
	https://github.com/mullvad/mullvadvpn-app-binaries/archive/${BINARIES_COMMIT}.tar.gz -> ${BINARIES_DIST}
	https://github.com/sat0sh1c/mullvad_tarball/releases/download/mullvad-vpn-${PV}/mullvad-vpn-${PV}-crates.tar.xz
	${CARGO_CRATE_URIS}
"
S="${WORKDIR}/mullvadvpn-app-${PV}"

LICENSE="GPL-3"
SLOT="0"
KEYWORDS="~amd64"
RESTRICT="mirror test"

RDEPEND="
	sys-apps/dbus
"
BDEPEND="
	sys-apps/dbus
	virtual/pkgconfig
"

PATCHES=( "${FILESDIR}/${PN}-${PV}-firewall-ipv4-fallback.patch" )

src_unpack() {
	cargo_src_unpack

	rm -rf "${S}/dist-assets/binaries" || die
	mv "${WORKDIR}"/mullvadvpn-app-binaries-* "${S}/dist-assets/binaries" || die
}

src_configure() {
	cargo_src_configure \
		-p mullvad-daemon --bin mullvad-daemon \
		-p mullvad-cli --bin mullvad \
		-p mullvad-exclude --bin mullvad-exclude \
		-p mullvad-setup --bin mullvad-setup \
		-p mullvad-problem-report --bin mullvad-problem-report
}

src_install() {
	local target_dir
	target_dir="$(cargo_target_dir)"

	dobin "${target_dir}/mullvad-daemon" "${target_dir}/mullvad" "${target_dir}/mullvad-exclude"

	exeinto "/opt/Mullvad VPN/resources"
	doexe "${target_dir}/mullvad-setup" "${target_dir}/mullvad-problem-report"
	insinto "/opt/Mullvad VPN/resources"
	doins dist-assets/ca.crt
	insinto "/opt/Mullvad VPN/resources/relays"
	doins dist-assets/relays/relays.json

	newinitd "${FILESDIR}/mullvad-daemon.initd" mullvad-daemon

	dodoc README.md CHANGELOG.md
}

pkg_postinst() {
	elog "Enable and start the daemon with:"
	elog "  rc-update add mullvad-daemon default"
	elog "  rc-service mullvad-daemon start"
	elog "Then log in and configure it with the 'mullvad' CLI."
	elog
	elog "Required kernel options: CONFIG_NF_TABLES, CONFIG_NF_TABLES_IPV4,"
	elog "CONFIG_NFT_CT, CONFIG_NFT_MASQ, CONFIG_NFT_REJECT_IPV4,"
	elog "CONFIG_NF_CONNTRACK, CONFIG_TUN and CONFIG_WIREGUARD."
	elog "The firewall patch falls back to the IPv4 nftables family when the"
	elog "kernel lacks CONFIG_NF_TABLES_INET (which depends on CONFIG_IPV6)."
}
