#!/bin/sh

# name of directory after extracting the archive in working directory
PKG_DIR="mosquitto-2.1.4"

# name of the archive in dl directory
PKG_ARCHIVE_FILE="${PKG_DIR}.tar.gz"

# download link for the sources to be stored in dl directory
PKG_DOWNLOAD="https://mosquitto.org/files/source/${PKG_ARCHIVE_FILE}"

# md5 checksum of archive in dl directory
PKG_CHECKSUM="ca30b26ccd3041c0e11fc407fe4f2e62bc445e8d8dea94a083cc60c09bd5ea30"



SCRIPTSDIR=$(dirname $0)
HELPERSDIR="${SCRIPTSDIR}/helpers"
TOPDIR=$(realpath ${SCRIPTSDIR}/../..)
. ${TOPDIR}/scripts/common_settings.sh
. ${HELPERSDIR}/functions.sh
PKG_ARCHIVE="${DOWNLOADS_DIR}/${PKG_ARCHIVE_FILE}"
PKG_SRC_DIR="${SOURCES_DIR}/${PKG_DIR}"
PKG_BUILD_DIR="${BUILD_DIR}/${PKG_DIR}"
PKG_INSTALL_DIR="${PKG_BUILD_DIR}/install"

configure()
{
    # disable building plugins, we don't have sqlite
    sed -i 's|DIRS=libcommon lib apps client plugins src|DIRS=libcommon lib apps client src|' "${PKG_BUILD_DIR}/Makefile"
}

compile()
{
    copy_overlay
    cd "${PKG_BUILD_DIR}"
    CC="${M3_CROSS_COMPILE}gcc" \
        CXX=$CC \
        CFLAGS="${M3_CFLAGS} -I${STAGING_INCLUDE}" \
        CPPFLAGS="${M3_CFLAGS} -I${STAGING_INCLUDE}" \
        LDFLAGS="${M3_LDFLAGS} -L${STAGING_LIB} -lcrypto -lssl" \
        make \
            "${M3_MAKEFLAGS}" \
            WITH_UUID=no \
            WITH_EC=yes \
            WITH_DOCS=no \
            WITH_EDITLINE=no \
            WITH_WEBSOCKETS=yes \
            WITH_HTTP_API=no \
            WITH_SQLITE=no \
            DESTDIR="${PKG_INSTALL_DIR}" install \
            || exit_failure "failed to install ${PKG_DIR} to ${PKG_INSTALL_DIR}"
}

install_staging()
{
    cd "${PKG_BUILD_DIR}"
    CC="${M3_CROSS_COMPILE}gcc" \
        CXX=$CC \
        CFLAGS="${M3_CFLAGS} -I${STAGING_INCLUDE}" \
        CPPFLAGS="${M3_CFLAGS} -I${STAGING_INCLUDE}" \
        LDFLAGS="${M3_LDFLAGS} -L${STAGING_LIB} -lcrypto -lssl" \
        make \
            "${M3_MAKEFLAGS}" \
            WITH_UUID=no \
            WITH_EC=yes \
            WITH_DOCS=no \
            WITH_EDITLINE=no \
            WITH_WEBSOCKETS=yes \
            WITH_HTTP_API=no \
            WITH_SQLITE=no \
            DESTDIR="${STAGING_DIR}" install \
            || exit_failure "failed to install ${PKG_DIR}"
}

. ${HELPERSDIR}/call_functions.sh
