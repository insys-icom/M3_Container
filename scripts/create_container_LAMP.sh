#!/bin/bash

DESCRIPTION="Container offers classic LAMP stack"
CONTAINER_NAME="container_LAMP"
ROOTFS_LIST="rootfs_list_LAMP.txt"

PACKAGES_1=(
    "libxcrypt-4.5.2.sh"
    "mcip.sh"
    "cacert-2026-10-20.sh"
    "zlib-1.3.2.sh"
    "tzdb-2026e.sh"
)
PACKAGES_2=(
    "pcre2-10.49.sh"
    "openssl-3.6.5.sh"
    "apr-1.7.6.sh"
    "libuuid-1.0.3.sh"
    "nghttp2-1.70.0.sh"
    "jansson-2.15.1.sh"
    "expat-2.9.0.sh"
    "libxml2-v2.9.14.sh"
    "mcip-tool-v4.sh"
)
PACKAGES_3=(
    "busybox-1.38.0.sh"
    "dropbear-2026.94.sh"
    "metalog-20260902.sh"
    "apr-util-1.6.5.sh"
    "sqlite-src-3540100.sh"
    "ncurses-6.6.sh"
)
PACKAGES_4=(
    "nano-9.3.sh"
    "httpd-2.4.69.sh"
)
PACKAGES_5=(
    "php-8.5.12.sh"
)

PACKAGES=(
    PACKAGES_1[@]
    PACKAGES_2[@]
    PACKAGES_3[@]
    PACKAGES_4[@]
    PACKAGES_5[@]
)

# in case $1 is "do_nothing" this script will end here
[ "$1" == "do_nothing" ] && return

. $(realpath $(dirname ${BASH_SOURCE[0]}))/create.sh "${@}"
