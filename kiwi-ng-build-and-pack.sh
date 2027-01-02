#!/bin/sh
set -eux

# Configuration (override via environment variables)
PROFILE="${PROFILE:-}"
DEBUG="${DEBUG:-}"
FORMATS="${FORMATS:-qcow2}"       # space-separated: qcow2 vmdk ova vhdx
QCOW2_COMP="${QCOW2_COMP:-}"      # zstd
BOOT_TEST="${BOOT_TEST:-1}"       # 1 = verify raw image boots to login prompt
BOOT_TIMEOUT="${BOOT_TIMEOUT:-180}"

if [ -n "${PROFILE}" ]
then
    OUT_DIR="/work/out-${PROFILE}"
else
    OUT_DIR="/work/out"
fi

LOG_FILE="${OUT_DIR}/kiwi-build.log"
LOG_FIFO="${OUT_DIR}/.kiwi.fifo"
KIWI_PID=""
QEMU_PID=""

cleanup()
{
    rc=$?
    trap - EXIT INT TERM

    for pid in "${KIWI_PID}" "${QEMU_PID}"
    do
        if [ -n "${pid}" ] && kill -0 "${pid}" 2>/dev/null
        then
            kill -TERM "${pid}" 2>/dev/null || true
            wait "${pid}" 2>/dev/null || true
        fi
    done

    rm -f "${LOG_FIFO}" "${OUT_DIR}/.boot-test.qcow2" "${OUT_DIR}/.OVMF_VARS.fd"

    echo "==> Cleaning up mounts and loop devices for ${OUT_DIR}"

    if [ -d "${OUT_DIR}" ]
    then
        awk -v dir="${OUT_DIR}" '$2 ~ "^"dir { print $2 }' /proc/mounts \
            | sort -r \
            | while IFS= read -r mnt
            do
                umount -lf "${mnt}" 2>/dev/null || true
            done
    fi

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

set -- --type=oem system build --description=/work/src --target-dir="${OUT_DIR}"
if [ -n "${PROFILE}" ]
then
    set -- "--profile=${PROFILE}" "$@"
fi
if [ -n "$DEBUG" ]
then
    set -- --debug "$@"
fi

kiwi-ng "$@" > "${LOG_FIFO}" 2>&1 &
KIWI_PID=$!

tee "${LOG_FILE}" < "${LOG_FIFO}"

wait "${KIWI_PID}"
KIWI_PID=""
rm -f "${LOG_FIFO}"

cd "${OUT_DIR}"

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
        case "${QCOW2_COMP}" in
            zstd)
                qemu-img convert -f raw -O qcow2 -c -o compression_type=zstd \
                    "${RAW_FILE}" "${BASE}-zstd.qcow2"
                ;;
            *)
                qemu-img convert -f raw -O qcow2 -c \
                    "${RAW_FILE}" "${BASE}.qcow2"
                ;;
        esac
        ;;
esac

case " ${FORMATS} " in
    *" vmdk "*|*" ova "*)
        qemu-img convert -f raw -O vmdk -o subformat=streamOptimized,adapter_type=lsilogic \
            "${RAW_FILE}" "${BASE}.vmdk"
        ;;
esac

case " ${FORMATS} " in
    *" ova "*)
        cp /work/template.ovf ./
        tar --format=ustar -cvf "${BASE}.ova" template.ovf "${BASE}.vmdk"
        # Remove standalone vmdk if only ova was requested
        case " ${FORMATS} " in
            *" vmdk "*)
                ;;
            *)
                rm -f "${BASE}.vmdk"
                ;;
        esac
        ;;
esac

case " ${FORMATS} " in
    *" vhdx "*)
        qemu-img convert -f raw -O vhdx -S 4k -o subformat=dynamic \
            "${RAW_FILE}" "${BASE}.vhdx"
        zstd -T0 -9 "${BASE}.vhdx" -o "${BASE}.vhdx.zst"
        rm -f "${BASE}.vhdx"
        ;;
esac

echo "==> Generating checksums"
for img in *.qcow2 *.vmdk *.ova *.vhdx.zst
do
    if [ -e "$img" ]
    then
        sha256sum "$img" > "$img.sha256sum.txt"
    fi
done

if [ "${BOOT_TEST}" = "1" ]
then
    echo "==> Verifying ${RAW_FILE} boots to login prompt (timeout: ${BOOT_TIMEOUT}s)"
    BOOT_LOG="${OUT_DIR}/boot-test.log"
    TEST_OVERLAY="${OUT_DIR}/.boot-test.qcow2"
    OVMF_VARS_TMP="${OUT_DIR}/.OVMF_VARS.fd"

    # Create a throwaway CoW overlay so the .raw image stays pristine
    qemu-img create -f qcow2 -F raw -b "${OUT_DIR}/${RAW_FILE}" "${TEST_OVERLAY}" >/dev/null
    cp /usr/share/OVMF/OVMF_VARS_4M.fd "${OVMF_VARS_TMP}"

    ACCEL_ARGS="-machine q35"
    if [ -w /dev/kvm ]
    then
        ACCEL_ARGS="-machine q35,accel=kvm -cpu host"
    fi

    # Boot via UEFI and stream serial console (ttyS0) to BOOT_LOG
    qemu-system-x86_64 \
        ${ACCEL_ARGS} \
        -m 2048 \
        -smp 2 \
        -nographic \
        -no-reboot \
        -drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
        -drive if=pflash,format=raw,file="${OVMF_VARS_TMP}" \
        -drive file="${TEST_OVERLAY}",format=qcow2,if=virtio \
        -netdev user,id=net0 \
        -device virtio-net-pci,netdev=net0 \
        > "${BOOT_LOG}" 2>&1 &
    QEMU_PID=$!

    elapsed=0
    boot_ok=0
    while [ "${elapsed}" -lt "${BOOT_TIMEOUT}" ]
    do
        if grep -Eq "login:[[:space:]]*$" "${BOOT_LOG}" 2>/dev/null
        then
            boot_ok=1
            break
        fi
        if ! kill -0 "${QEMU_PID}" 2>/dev/null
        then
            echo "Error: QEMU exited unexpectedly during boot test." >&2
            break
        fi
        sleep 2
        elapsed=$((elapsed + 2))
    done

    kill -TERM "${QEMU_PID}" 2>/dev/null || true
    wait "${QEMU_PID}" 2>/dev/null || true
    QEMU_PID=""
    rm -f "${TEST_OVERLAY}" "${OVMF_VARS_TMP}"

    if [ "${boot_ok}" -eq 1 ]
    then
        echo "==> Boot test PASSED: Login prompt reached in ${elapsed}s"
    else
        echo "==> Boot test FAILED after ${elapsed}s. Last 40 lines of ${BOOT_LOG}:" >&2
        tail -n 40 "${BOOT_LOG}" >&2
        exit 1
    fi
fi
