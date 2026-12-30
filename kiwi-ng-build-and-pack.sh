#!/bin/sh
set -eux

# Configuration (override via environment variables)
PROFILE="${PROFILE:-}"
DEBUG="${DEBUG:-}"
FORMATS="${FORMATS:-qcow2}"       # space-separated: qcow2 ova vhdx
QCOW2_COMP="${QCOW2_COMP:-zstd}" # zstd | zlib | auto

if [ -n "${PROFILE}" ]
then
    OUT_DIR="/work/out-${PROFILE}"
else
    OUT_DIR="/work/out"
fi

LOG_FILE="${OUT_DIR}/kiwi-build.log"
LOG_FIFO="${OUT_DIR}/.kiwi.fifo"
KIWI_PID=""

cleanup()
{
    rc=$?
    trap - EXIT INT TERM

    if [ -n "${KIWI_PID}" ] && kill -0 "${KIWI_PID}" 2>/dev/null
    then
        kill -TERM "${KIWI_PID}" 2>/dev/null || true
        wait "${KIWI_PID}" 2>/dev/null || true
    fi

    rm -f "${LOG_FIFO}"

    echo "==> Cleaning up mounts and loop devices for ${OUT_DIR}"

    # 1. Unmount any leftover mounts under OUT_DIR (deepest paths first)
    if [ -d "${OUT_DIR}" ]
    then
        awk -v dir="${OUT_DIR}" '$2 ~ "^"dir { print $2 }' /proc/mounts \
            | sort -r \
            | while IFS= read -r mnt
            do
                umount -lf "${mnt}" 2>/dev/null || true
            done
    fi

    # 2. Remove partition mappings and detach loop devices backed by OUT_DIR
    losetup -a | while IFS=: read -r loopdev rest
    do
        case "$rest" in
            *"(${OUT_DIR}/"*)
                kpartx -d "${loopdev}" 2>/dev/null || true
                losetup -d "${loopdev}" 2>/dev/null || true
                ;;
        esac
    done

    exit "$rc"
}
trap cleanup EXIT INT TERM

echo "==> Building image into ${OUT_DIR}"
rm -rf "${OUT_DIR}"
mkdir -p "${OUT_DIR}"
mkfifo "${LOG_FIFO}"

# Assemble kiwi-ng flags safely using POSIX positional parameters
set -- --type=oem system build --description=/work/src --target-dir="${OUT_DIR}"
if [ -n "${PROFILE}" ]
then
    set -- "--profile=${PROFILE}" "$@"
fi
if [ -n "$DEBUG" ]
then
    set -- --debug "$@"
fi

# Run kiwi-ng in background writing to FIFO, watch via tee in foreground
kiwi-ng "$@" > "${LOG_FIFO}" 2>&1 &
KIWI_PID=$!

tee "${LOG_FILE}" < "${LOG_FIFO}"

# Reap kiwi-ng to propagate its exit status under set -e
wait "${KIWI_PID}"
KIWI_PID=""
rm -f "${LOG_FIFO}"

cd "${OUT_DIR}"

# Auto-detect the single .raw artifact produced by kiwi-ng
RAW_FILE=""
for f in *.raw
do
    if [ -e "${f}" ]
    then
        RAW_FILE="${f}"
        break
    fi
done

if [ -z "${RAW_FILE}" ]
then
    echo "Error: No .raw image found in ${OUT_DIR}" >&2
    exit 1
fi

BASE="${RAW_FILE%.raw}"
echo "==> Converting ${RAW_FILE} (formats: ${FORMATS}, qcow2: ${QCOW2_COMP})"

case " ${FORMATS} " in
    *" qcow2 "*)
        COMP="${QCOW2_COMP}"
        if [ "${COMP}" = "auto" ]
        then
            if qemu-img convert -O qcow2 --help 2>&1 | grep -q "compression_type"
            then
                COMP="zstd"
            else
                COMP="zlib"
            fi
        fi

        case "${COMP}" in
            zstd)
                qemu-img convert -f raw -O qcow2 -c -o compression_type=zstd \
                    "${RAW_FILE}" "${BASE}-zstd.qcow2"
                ;;
            zlib)
                qemu-img convert -O qcow2 -c \
                    "${RAW_FILE}" "${BASE}.qcow2"
                ;;
            *)
                echo "Error: Unknown QCOW2_COMP='${COMP}' (expected zstd, zlib, or auto)" >&2
                exit 1
                ;;
        esac
        ;;
esac

case " ${FORMATS} " in
    *" ova "*)
        qemu-img convert -f raw -O vmdk -o subformat=streamOptimized,adapter_type=lsilogic \
            "${RAW_FILE}" "${BASE}.vmdk"
        cp /work/template.ovf ./
        tar --format=ustar -cvf "${BASE}.ova" template.ovf "${BASE}.vmdk"
        ;;
esac

case " ${FORMATS} " in
    *" vhdx "*)
        qemu-img convert -f raw -O vhdx -S 4k -o subformat=dynamic \
            "${RAW_FILE}" "${BASE}.vhdx"
        zstd -T0 -9 "${BASE}.vhdx" -o "${BASE}.vhdx.zst"
        ;;
esac

echo "==> Generating checksums"
for img in *.qcow2 *.ova *.vhdx.zst
do
    if [ -e "$img" ]
    then
        sha256sum "$img" > "$img.sha256sum.txt"
    fi
done
