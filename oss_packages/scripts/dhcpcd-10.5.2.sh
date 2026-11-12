#!/bin/sh

# name of directory after extracting the archive in working directory
PKG_DIR="dhcpcd-10.5.2"

# name of the archive in dl directory (use "none" if empty)
PKG_ARCHIVE_FILE="${PKG_DIR}.tar.xz"

# download link for the sources to be stored in dl directory (use "none" if empty)
PKG_DOWNLOAD="https://github.com/NetworkConfiguration/dhcpcd/releases/download/v10.5.2/${PKG_ARCHIVE_FILE}"

# md5 checksum of archive in dl directory (use "none" if empty)
PKG_CHECKSUM="3e476657fdb6eeb38b277da3a48d0ac0113ecce5858ebdcddff2b629faed52b4"



SCRIPTSDIR=$(dirname $0)
HELPERSDIR="${SCRIPTSDIR}/helpers"
TOPDIR=$(realpath ${SCRIPTSDIR}/../..)
. "${TOPDIR}/scripts/common_settings.sh"
. "${HELPERSDIR}/functions.sh"
PKG_ARCHIVE="${DOWNLOADS_DIR}/${PKG_ARCHIVE_FILE}"
PKG_SRC_DIR="${SOURCES_DIR}/${PKG_DIR}"
PKG_BUILD_DIR="${BUILD_DIR}/${PKG_DIR}"
PKG_INSTALL_DIR="${PKG_BUILD_DIR}/install"

configure()
{
    cd "${PKG_BUILD_DIR}"
    LDFLAGS="${M3_LDFLAGS} -L${STAGING_LIB}" \
    CFLAGS="${M3_CFLAGS} -L${STAGING_LIB} -I${STAGING_INCLUDE}" \
    ./configure --target="${M3_TARGET}" \
                --host="${M3_TARGET}" \
                --prefix="" \
                --disable-privsep \
                --with-openssl \
                --without-udev \
                --localstatedir="/var/run/dhcpcd" || exit_failure "failed to configure ${PKG_DIR}"
}

compile()
{
    cd "${PKG_BUILD_DIR}"
    make ${M3_MAKEFLAGS} || exit_failure "failed to build ${PKG_DIR}"
    make DESTDIR="${PKG_INSTALL_DIR}" install || exit_failure "failed to install ${PKG_DIR} to ${PKG_INSTALL_DIR}"
}

install_staging()
{
    cd "${PKG_BUILD_DIR}"
    rm -f "${STAGING_DIR}/sbin/dhcpcd"
    mkdir -p "${STAGING_DIR}/sbin"
    cp -av "${PKG_INSTALL_DIR}/sbin/dhcpcd" "${STAGING_DIR}/sbin/dhcpcd" || exit_failure "failed to install ${PKG_DIR} to ${STAGING_DIR}"
}

. ${HELPERSDIR}/call_functions.sh
