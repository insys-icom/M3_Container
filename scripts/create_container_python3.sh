#!/bin/bash

DESCRIPTION="Container running Python 3"
CONTAINER_NAME="container_python3"
ROOTFS_LIST="rootfs_list_python3.txt"

PACKAGES_1=(
    "libxcrypt-4.5.2.sh"
    "mcip.sh"
    "cacert-2026-10-20.sh"
    "zlib-1.3.2.sh"
    "tzdb-2026e.sh"
)
PACKAGES_2=(
    "lz4-1.10.0.sh"
    "bzip2-1.0.8.sh"
    "pcre2-10.49.sh"
    "openssl-3.6.5.sh"
    "libuuid-1.0.3.sh"
    "libffi-3.8.0.sh"
    "xz-5.8.4.sh"
    "certifi.sh"
    "charset-normalizer-3.5.2.sh"
    "idna-3.20.sh"
    "requests-2.34.2.sh"
    "urllib3-2.8.0.sh"
    "paho.mqtt.eclipse-2.1.0.sh"
    "pyserial-3.5.sh"
    "pymodbus-3.16.1.sh"
    "mcip-tool-v4.sh"
)
PACKAGES_3=(
    "busybox-1.38.0.sh"
    "dropbear-2026.94.sh"
    "sqlite-src-3540100.sh"
    "metalog-20260902.sh"
    "ncurses-6.6.sh"
)
PACKAGES_4=(
    "nano-9.3.sh"
    "python-3.15.1.sh"
)

PACKAGES=(
    PACKAGES_1[@]
    PACKAGES_2[@]
    PACKAGES_3[@]
    PACKAGES_4[@]
)

# in case $1 is "do_nothing" this script will end here
[ "$1" == "do_nothing" ] && return

. $(realpath $(dirname ${BASH_SOURCE[0]}))/create.sh "${@}"
