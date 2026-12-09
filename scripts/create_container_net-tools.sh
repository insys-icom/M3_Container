#!/bin/bash

DESCRIPTION="Container with a few network debugging tools"
CONTAINER_NAME="container_net-tools"
ROOTFS_LIST="rootfs_list_net-tools.txt"

PACKAGES_1=(
    "libxcrypt-4.5.2.sh"
    "mcip.sh"
    "cacert-2026-12-03.sh"
    "zlib-1.4.sh"
    "cJSON-1.7.19.sh"
    "tzdb-2026f.sh"
)
PACKAGES_2=(
    "lz4-1.10.0.sh"
    "pcre2-10.49.sh"
    "openssl-3.5.10.sh"
    "nghttp2-1.71.0.sh"
    "libpcap-1.11.1.sh"
    "libcap-ng-0.8.5.sh"
    "iptables-1.8.13.sh"
    "c-ares-1.34.9.sh"
    "wireguard-tools-v1.0.20210914.sh"
    "mcip-tool-v4.sh"
)
PACKAGES_3=(
    "busybox-1.38.0.sh"
    "dropbear-2026.94.sh"
    "metalog-20260902.sh"
    "dnsmasq-2.93.sh"
    "openvpn-2.7.10.sh"
    "tcpdump-4.99.7.sh"
    "iperf-3.22.1.sh"
    "stunnel-5.82.sh"
    "libssh2-1.11.1.sh"
    "socat-1.8.1.3.sh"
    "libwebsockets-5.1.sh"
    "bftpd-6.7.sh"
    "rsync-3.4.1.sh"
    "libevent-2.1.13-stable.sh"
    "wpa_supplicant-2.12.1.sh"
)
PACKAGES_4=(
    "curl-8.23.0.sh"
    "nmap-7.99.sh"
    "mosquitto-2.1.4.sh"
    "addrwatch-1.0.2.sh"
)

PACKAGES=(
    PACKAGES_1[@]
    PACKAGES_2[@]
    PACKAGES_3[@]
    PACKAGES_4[@]
)

CLOSED_PACKAGES_1=(
    "container_pcap.sh"
)
CLOSED_PACKAGES=(
    CLOSED_PACKAGES_1[@]
)

# in case $1 is "do_nothing" this script will end here
[ "$1" == "do_nothing" ] && return

. $(realpath $(dirname ${BASH_SOURCE[0]}))/create.sh "${@}"
