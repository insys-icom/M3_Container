#!/bin/bash
#
# Build an Alpine Linux container image for the M3 without the SDK.
#
# It downloads the official Alpine minirootfs, installs packages with a static
# apk, adjusts it for the M3 (OpenRC from /etc/inittab, services in the
# "default" runlevel, M3 mount points), optionally copies an application
# directory on top of it and packs it in the format of scripts/mk_container.sh:
#
#   <name>.tar  =  MANIFEST + <name>.tar.xz  (everything below "rootfs/")
#
# Needs: bash, curl, tar, xz, md5sum, openssl. Does NOT need root and does not
# depend on the location of this script or the current directory.
#
# Downloads are cached in ${M3_ALPINE_CACHE}, the build happens in a temporary
# directory below ${TMPDIR:-/tmp}, which is removed at the end.

usage()
{
    cat << EOF
Usage: $(basename "$0") [-a ARCH] [-n NAME] [-d OUTPUT_DIR] [-o OVERLAY_DIR [-f]]
                          [-p "PACKAGE ..."] [-s "SERVICE ..."] [-m DESCRIPTION] [-v ALPINE_BRANCH]
    -a  architecture: armv7 (default) or aarch64
    -n  name of the container, the result is <OUTPUT_DIR>/<NAME>.tar (default: Alpine)
    -d  directory for the result (default: current directory)
    -o  directory that is copied 1:1 on top of the root file system, e.g. containing "root/app" and "service"
    -f  allow the overlay to overwrite files of the Alpine root file system (default: abort)
    -p  additional Alpine packages to install, can be given several times
    -s  additional OpenRC services to start in the default runlevel, can be given several times
    -m  description in the MANIFEST (default: "Alpine Linux with SSH server")
    -v  Alpine branch (default: v3.20)
EOF
}

# the base of every container: OpenRC as init and an SSH server for the login
PACKAGES="openrc dropbear openssh-sftp-server"
SERVICES="local dropbear"

ARCH="armv7"
CONTAINER_NAME="Alpine"
BRANCH="v3.20"
DESCRIPTION="Alpine Linux with SSH server"
OUTPUT_DIR="."
OVERLAY_DIR=""
ALLOW_OVERWRITE=""
ROOT_PASSWORD="root"

while getopts "a:n:d:o:fp:s:m:v:h" OPTION ; do
    case "${OPTION}" in
        a) ARCH="${OPTARG}" ;;
        n) CONTAINER_NAME="${OPTARG}" ;;
        d) OUTPUT_DIR="${OPTARG}" ;;
        o) OVERLAY_DIR="${OPTARG}" ;;
        f) ALLOW_OVERWRITE="yes" ;;
        p) PACKAGES="${PACKAGES} ${OPTARG}" ;;
        s) SERVICES="${SERVICES} ${OPTARG}" ;;
        m) DESCRIPTION="${OPTARG}" ;;
        v) BRANCH="${OPTARG}" ;;
        h) usage; exit 0 ;;
        *) usage; exit 1 ;;
    esac
done

set -e

case "${ARCH}" in
    armv7)   FILETYPE="Container" ;;
    aarch64) FILETYPE="Container ARM64" ;;
    *) echo "unsupported architecture \"${ARCH}\", use armv7 or aarch64"; exit 1 ;;
esac

# the directories are used after changing the working directory
if [ -n "${OVERLAY_DIR}" ] ; then
    [ -d "${OVERLAY_DIR}" ] || { echo "overlay directory \"${OVERLAY_DIR}\" does not exist"; exit 1; }
    OVERLAY_DIR=$(realpath "${OVERLAY_DIR}")
fi
mkdir -p "${OUTPUT_DIR}"
OUTPUT_DIR=$(realpath "${OUTPUT_DIR}")

CACHE="${M3_ALPINE_CACHE:-${TMPDIR:-/tmp}/m3-alpine-cache-$(id -u)}"
MIRROR="https://dl-cdn.alpinelinux.org/alpine/${BRANCH}"
mkdir -p "${CACHE}"

WORK=$(mktemp -d "${TMPDIR:-/tmp}/m3-alpine-build.XXXXXX")
trap 'rm -rf "${WORK}"' EXIT
ROOTFS="${WORK}/stage/rootfs"
mkdir -p "${ROOTFS}"

echo "  -> Downloading minirootfs for ${ARCH}"
MINIROOTFS=$(curl -fsS "${MIRROR}/releases/${ARCH}/latest-releases.yaml" \
    | sed -n 's/^ *file: \(alpine-minirootfs-.*\.tar\.gz\)$/\1/p' | head -n 1)
[ -n "${MINIROOTFS}" ] || { echo "minirootfs not found in ${MIRROR}"; exit 1; }
if ! [ -e "${CACHE}/${MINIROOTFS}" ] ; then
    curl -fsS -o "${CACHE}/${MINIROOTFS}.part" "${MIRROR}/releases/${ARCH}/${MINIROOTFS}"
    mv "${CACHE}/${MINIROOTFS}.part" "${CACHE}/${MINIROOTFS}"
fi
tar -xzpf "${CACHE}/${MINIROOTFS}" -C "${ROOTFS}" --no-same-owner --exclude='./dev/*'

echo "  -> Installing packages: ${PACKAGES}"
# the host architecture is irrelevant for installing: a static x86_64 apk
# unpacks the target packages without running them (--no-scripts)
curl -fsS -o "${WORK}/APKINDEX.tar.gz" "${MIRROR}/main/x86_64/APKINDEX.tar.gz"
APK_STATIC_VERSION=$(tar -xzOf "${WORK}/APKINDEX.tar.gz" APKINDEX \
    | awk '/^P:apk-tools-static$/{f=1} f&&/^V:/{sub(/^V:/,""); print; exit}')
APK_STATIC="${CACHE}/apk.static-${BRANCH}-${APK_STATIC_VERSION}"
if ! [ -e "${APK_STATIC}" ] ; then
    curl -fsS -o "${WORK}/apk-tools-static.apk" "${MIRROR}/main/x86_64/apk-tools-static-${APK_STATIC_VERSION}.apk"
    tar -xzf "${WORK}/apk-tools-static.apk" -C "${WORK}" sbin/apk.static 2>/dev/null
    mv "${WORK}/sbin/apk.static" "${APK_STATIC}"
fi
# apk caches the packages in a directory linked as /etc/apk/cache of the root file system, the
# link must not be part of the container; the indexes are always refreshed (--cache-max-age 0)
APK_CACHE="${CACHE}/apk-${BRANCH}-${ARCH}"
mkdir -p "${APK_CACHE}"
ln -s "${APK_CACHE}" "${ROOTFS}/etc/apk/cache"
# as non-root apk can not chown directories, which only produces the message filtered here:
# the owners are set to root while packing the archive anyway
"${APK_STATIC}" --root "${ROOTFS}" --arch "${ARCH}" --no-scripts --no-progress --cache-max-age 0 \
    -X "${MIRROR}/main" -X "${MIRROR}/community" add ${PACKAGES} \
    2> >(grep -v 'updating directory permissions' >&2)
rm "${ROOTFS}/etc/apk/cache"

echo "  -> Adjusting for the M3"
cd "${ROOTFS}"
# canonical path, needed to detect symbolic links of the root file system while copying the overlay
ROOTFS=$(pwd -P)

# mount points used by the M3 and the "shared"/"licence" convention of the native containers
mkdir -p data/etc devices shared licence dev proc sys run tmp
chmod 1777 tmp

# the M3 mounts /dev, /proc, /sys and sets up networking before the container starts,
# so OpenRC must only run what is explicitly enabled below
cat > etc/inittab << EOF
# /run is part of the container's root file system and keeps the OpenRC state of the
# last run, which would make OpenRC believe that the services are still started
::sysinit:/bin/rm -rvf /run/openrc /run/openrc/*.pid
::sysinit:/sbin/openrc sysinit
::sysinit:/sbin/openrc boot
::wait:/sbin/openrc default

# serial console of the M3, login via SSH is the default
#::respawn:/sbin/getty -n -l /bin/sh 115200 /devices/2_serial1

::ctrlaltdel:/sbin/reboot
::shutdown:/sbin/openrc shutdown
EOF

rm -f etc/runlevels/*/*
mkdir -p etc/runlevels/{sysinit,boot,default,shutdown,nonetwork}
for service in ${SERVICES} ; do
    ln -s "/etc/init.d/${service}" "etc/runlevels/default/${service}"
done

# "need net" would make OpenRC start the "networking" service, which fails because the
# network is configured by the M3 and not by /etc/network/interfaces, so dropbear would never start
sed -i '/^[[:space:]]*need net[[:space:]]*$/d' etc/init.d/dropbear
! grep -q 'need net' etc/init.d/dropbear || { echo "failed to remove \"need net\" from dropbear"; exit 1; }

# the gateway and DNS are configured by the router, take them over
mkdir -p etc/local.d
cat > etc/local.d/routes.start << 'EOF'
#!/bin/sh

## If the gateway has not been configured by the router, the gateway address can be set here
#GATEWAY="192.168.1.1"

## If the DNS server address is different than the gateway address, the DNS server address can be set here
#DNS="192.168.1.1"

# detect, if the router configuration already configured a gateway
GATEWAY_GIVEN=$(ip route show | grep default | cut -d' ' -f 3)

# set the gateway that has been configured manually
if [ "${GATEWAY}" != "" ] ; then
    ip route del default
    ip route add default via "${GATEWAY}"
fi

# set the DNS that has been configured manually or use the gateway of the router configuration
if [ "${DNS}" != "" ] ; then
    echo "nameserver ${DNS}" > /etc/resolv.conf
elif [ "${GATEWAY_GIVEN}" != "" ] ; then
    echo "nameserver ${GATEWAY_GIVEN}" > /etc/resolv.conf
fi
EOF
chmod 0755 etc/local.d/routes.start

# root password for the first login, CHANGE IT after the first login
HASH=$(openssl passwd -6 "${ROOT_PASSWORD}")
sed -i "s|^root:[^:]*:|root:${HASH}:|" etc/shadow

# copy the overlay 1:1 on top of the root file system
if [ -n "${OVERLAY_DIR}" ] ; then
    echo "  -> Copying overlay ${OVERLAY_DIR}"
    CONFLICTS=0
    # %y = type (d, f, l, ...), %P = path relative to the overlay
    while IFS= read -r -d '' TYPE && IFS= read -r -d '' ENTRY ; do
        TARGET="${ROOTFS}/${ENTRY}"
        if [ "${TYPE}" = "d" ] ; then
            # a directory of the overlay must not end up somewhere else through a symbolic link of the
            # root file system (e.g. /var/run -> /run), nor replace anything that is not a directory
            if [ -L "${TARGET}" ] || { [ -e "${TARGET}" ] && ! [ -d "${TARGET}" ] ; } ; then
                echo "   ERROR: /${ENTRY} is a directory in the overlay, but not in the root file system"
                CONFLICTS=$((CONFLICTS + 1))
                ALLOW_OVERWRITE_FATAL=1
            fi
        elif [ -e "${TARGET}" ] || [ -L "${TARGET}" ] ; then
            if [ -d "${TARGET}" ] && ! [ -L "${TARGET}" ] ; then
                echo "   ERROR: /${ENTRY} is a file in the overlay, but a directory in the root file system"
                ALLOW_OVERWRITE_FATAL=1
            else
                echo "   overlay overwrites /${ENTRY}"
            fi
            CONFLICTS=$((CONFLICTS + 1))
        fi
    done < <(find "${OVERLAY_DIR}" -mindepth 1 -printf '%y\0%P\0')

    if [ -n "${ALLOW_OVERWRITE_FATAL}" ] ; then
        echo "overlay does not fit to the root file system, aborting"
        exit 1
    elif [ "${CONFLICTS}" -gt 0 ] && [ -z "${ALLOW_OVERWRITE}" ] ; then
        echo "overlay would overwrite ${CONFLICTS} existing file(s), use -f if this is intended"
        exit 1
    fi

    # keep the permissions of existing directories (e.g. /etc), files are replaced, owners are set to root later
    tar -C "${OVERLAY_DIR}" -cf - . | tar -C "${ROOTFS}" -xpf - --no-same-owner --no-overwrite-dir
fi

# the services of the default runlevel can come with the overlay, so check them now
for service in ${SERVICES} ; do
    [ -e "etc/init.d/${service}" ] || { echo "OpenRC service \"${service}\" has no script /etc/init.d/${service}"; exit 1; }
done

echo "  -> Creating archive of containers root file system"
cd "${WORK}"
# Containers exported by the M3 itself are ONE xz block (single threaded, dictionary 256 KiB, no sizes in the
# block headers). A multi-threaded xz (-T0) writes several blocks with sizes in the headers, which the M3
# rejected ("container is defective"). -T1 is needed explicitly: xz 5.4 and newer use all CPUs by default.
tar -C stage --numeric-owner --owner=0 --group=0 -cf - rootfs | xz -0 -T1 > "${CONTAINER_NAME}.tar.xz"

{
    echo "FILENAME=${CONTAINER_NAME}.tar.xz"
    echo "FILESIZE=$(stat -c %s "${CONTAINER_NAME}.tar.xz")"
    echo "FILETYPE=${FILETYPE}"
    echo "DESCRIPTION=${DESCRIPTION}"
    echo "MD5SUM=$(md5sum "${CONTAINER_NAME}.tar.xz" | cut -b1-32)"
    echo ""
} > MANIFEST

CONTAINER_FILENAME="${OUTPUT_DIR}/${CONTAINER_NAME}.tar"
tar --owner=0 --group=0 -cf "${CONTAINER_FILENAME}.part" MANIFEST "${CONTAINER_NAME}.tar.xz"
mv "${CONTAINER_FILENAME}.part" "${CONTAINER_FILENAME}"

echo "  -> Final update packet with the container is stored in ${CONTAINER_FILENAME}"
