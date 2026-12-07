#!/bin/sh

# name of directory after extracting the archive in working directory
PKG_DIR="libwebsockets-5.1-stable"

# name of the archive in dl directory
PKG_ARCHIVE_FILE="${PKG_DIR}.zip"

# download link for the sources to be stored in dl directory
PKG_DOWNLOAD="https://github.com/warmcat/libwebsockets/archive/refs/heads/v${PKG_DIR#*-}.zip"

# md5 checksum of archive in dl directory (use "none" if empty)
PKG_CHECKSUM="7cbbd26fa70234569057ac280b372a952a84c8254f371d1f12d8ec3139101e5a"



SCRIPTSDIR=$(dirname $0)
HELPERSDIR="${SCRIPTSDIR}/helpers"
TOPDIR=$(realpath ${SCRIPTSDIR}/../..)
. "${TOPDIR}"/scripts/common_settings.sh
. "${HELPERSDIR}"/functions.sh
PKG_ARCHIVE="${DOWNLOADS_DIR}/${PKG_ARCHIVE_FILE}"
PKG_SRC_DIR="${SOURCES_DIR}/${PKG_DIR}"
PKG_BUILD_DIR="${BUILD_DIR}/${PKG_DIR}"
PKG_INSTALL_DIR="${PKG_BUILD_DIR}/install"

configure()
{
    cd "${PKG_BUILD_DIR}"
    cmake . \
        -DCMAKE_C_COMPILER="${M3_CROSS_COMPILE}"gcc \
        -DCMAKE_C_FLAGS="${M3_CFLAGS} -fPIC -I${STAGING_INCLUDE} -L${STAGING_LIB} -Wno-sign-compare" \
        -DCMAKE_AR="${AR}" \
        -DCMAKE_LINKER="${M3_CROSS_COMPILE}"ld \
        -DCMAKE_STRIP="${M3_CROSS_COMPILE}"strip \
        -DCMAKE_NM="${NM}" \
        -DCMAKE_RANLIB="${RANLIB}" \
        -DCMAKE_INSTALL_PREFIX="" \
        -DLWS_OPENSSL_INCLUDE_DIRS="${STAGING_INCLUDE}" \
        -DLWS_OPENSSL_LIBRARIES="${STAGING_LIB}/libssl.so;${STAGING_LIB}/libcrypto.so" \
        -DLWS_WITH_HTTP3=OFF \
        -DLWS_WITH_HTTP2=OFF \
        -DLWS_WITH_GNUTLS=OFF \
        -DLWS_IPV6=ON \
        -DLWS_UNIX_SOCK=ON \
        -DLWS_WITH_LIBCAP=OFF \
        -DLWS_WITH_LEJP=ON \
        -DLWS_WITH_LEJP_CONF=ON \
        -DLWS_WITHOUT_TESTAPPS=ON \
        -DLWS_WITHOUT_DAEMONIZE=OFF \
        -DLWS_WITHOUT_SERVER=OFF \
        -DLWS_WITHOUT_TEST_SERVER=ON \
        -DLWS_WITHOUT_TEST_SERVER_EXTPOLL=ON \
        -DLWS_WITHOUT_TEST_PING=ON \
        -DLWS_WITHOUT_TEST_CLIENT=ON \
        -DLWS_HAVE_SSL_EXTRA_CHAIN_CERTS=ON \
        || exit_failure "failed to configure ${PKG_DIR}"
}

compile()
{
    cd "${PKG_BUILD_DIR}"
    make "${M3_MAKEFLAGS}" || exit_failure "failed to build ${PKG_DIR}"
    make -j1 DESTDIR="${PKG_INSTALL_DIR}" install || exit_failure "failed to install ${PKG_DIR} to ${PKG_INSTALL_DIR}"
}

install_staging()
{
    cp -rv "${PKG_INSTALL_DIR}/include/"* "${STAGING_DIR}/include" || exit_failure "failed to install ${PKG_DIR} to ${STAGING_DIR}"
    if [ "${ARCH}" = "armv7" ] ; then
        echo "armv7"
        cp -rv "${PKG_INSTALL_DIR}/lib/"* "${STAGING_DIR}/lib" || exit_failure "failed to install ${PKG_DIR} to ${STAGING_DIR}"
    else
        echo "sonstwas"
        cp -rv "${PKG_INSTALL_DIR}/lib64/"* "${STAGING_DIR}/lib64" || exit_failure "failed to install ${PKG_DIR} to ${STAGING_DIR}"
    fi
}

. ${HELPERSDIR}/call_functions.sh
