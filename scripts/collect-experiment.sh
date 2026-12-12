<<<<<<< HEAD
=======

>>>>>>> origin/main
#!/usr/bin/env bash

set -u

OUT="${1:-diagnostics/$(date '+%Y%m%d-%H%M%S')}"

mkdir -p "$OUT"/{pci,iommu,acpi,tpm,security,hardware} || exit 1
OUT="$(realpath "$OUT")"

if [[ "$EUID" -ne 0 ]]; then
    if ! command -v sudo >/dev/null 2>&1; then
        echo "Error: sudo is required to collect some system information."
        exit 1
    fi
    sudo -v || exit 1
fi

capture() {
    local filename="$1"
    shift

    local output="$OUT/$filename"
    local status=0

    echo "[+] $filename"

    if ! command -v "$1" >/dev/null 2>&1; then
        echo "Command not available: $1" > "$output"
        return 0
    fi

    if [[ "$EUID" -eq 0 ]]; then
        "$@" > "$output" 2>&1 || status=$?
    else
        sudo "$@" > "$output" 2>&1 || status=$?
    fi

    if [[ "$status" -ne 0 ]]; then
        printf '\n[collector] Command failed with exit status: %s\n' \
            "$status" >> "$output"
        echo "[!] Collection failed: $filename (exit code $status)"
    fi

    return 0
}

# FILESYSTEM UUID REDACTION

redact_filesystem_uuids() {
    local file

    while IFS= read -r -d '' file; do
        if ! sed -E -i \
            's/((UUID|PARTUUID)=)"?[[:xdigit:]-]{8,}"?/\1[REDACTED]/Ig' \
            "$file"; then
            echo "[!] Failed to redact identifiers in: $file"
        fi
    done < <(find "$OUT" -type f -name '*.txt' -print0)
}

KERNEL="$(uname -r)"
CMDLINE="$(cat /proc/cmdline)"

# HARDWARE

capture "hardware/system-info.txt" bash -c '
    echo "===== CPU ====="
    lscpu

    echo
    echo "===== BIOS AND SYSTEM ====="

    for field in system-manufacturer system-product-name system-version bios-vendor bios-version bios-release-date; do
        printf "%s: " "$field"
        dmidecode -s "$field" 2>/dev/null || true
    done
'

capture "hardware/memory-map.txt" cat /proc/iomem
capture "hardware/kernel-build.txt" uname -a
capture "hardware/boot-parameters.txt" cat /proc/cmdline

# PCI

capture "pci/pci-devices.txt" lspci -nnvv
capture "pci/pci-tree.txt" lspci -tv
capture "pci/pci-00-12-4.txt" lspci -nn -s 00:12.4

capture "pci/pci-sysfs.txt" bash -c '
    for dev in /sys/bus/pci/devices/*; do
        [[ -e "$dev" ]] || continue

        echo "===== $(basename "$dev") ====="

        for attr in vendor device class; do
            if [[ -r "$dev/$attr" ]]; then
                printf "%s: " "$attr"
                cat "$dev/$attr"
            fi
        done

        if [[ -L "$dev/driver" ]]; then
            echo "Driver: $(readlink -f "$dev/driver")"
        else
            echo "Driver: none"
        fi

        echo
    done
'

# IOMMU AND DMAR

capture "iommu/iommu-groups.txt" bash -c '
    BASE="/sys/kernel/iommu_groups"

    if [[ ! -d "$BASE" ]]; then
        echo "IOMMU groups directory unavailable: $BASE"
        exit 0
    fi

    for group in "$BASE"/*; do
        [[ -d "$group" ]] || continue

        echo "===== GROUP $(basename "$group") ====="

        for dev in "$group"/devices/*; do
            [[ -e "$dev" ]] || continue
            echo "$(basename "$dev")"
        done

        echo
    done
'

capture "iommu/iommu-modules.txt" bash -c '
    echo "===== LOADED MODULES ====="
    lsmod | grep -Ei "iommu|intel.*vtd|vfio" || true

    echo
    echo "===== MODULE INFORMATION ====="

    for module in intel_iommu tpm_crb tpm_tis vfio; do
        echo "===== $module ====="
        modinfo "$module" 2>&1 | head -n 20
        echo
    done
'

capture "iommu/dmar-log.txt" bash -c '
    journalctl -k -b --no-pager |
    grep -iE "DMAR|IOMMU|VT-d|DMA.*fault|fault.*DMA" || true
'

capture "iommu/dmar-tpm-timeline.txt" bash -c '
    journalctl -k -b -o short-monotonic --no-pager |
    grep -iE "DMAR|IOMMU|VT-d|DMA.*fault|fault.*DMA|tpm|MSFT0101" || true
'

capture "iommu/kernel-config.txt" bash -c '
    KERNEL="$(uname -r)"
    CONFIG="/boot/config-$KERNEL"

    if [[ -r "$CONFIG" ]]; then
        grep -E "CONFIG_(INTEL_IOMMU|IOMMU|ACPI|TCG_TPM|TCG_CRB)" "$CONFIG"
    elif [[ -r /proc/config.gz ]]; then
        zcat /proc/config.gz |
        grep -E "CONFIG_(INTEL_IOMMU|IOMMU|ACPI|TCG_TPM|TCG_CRB)"
    else
        echo "Kernel configuration unavailable."
    fi
'

# ACPI

capture "acpi/acpi-table-list.txt" bash -c '
    for path in /sys/firmware/acpi/tables/*; do
        [[ -e "$path" ]] || continue
        ls -lh "$path"
    done
'

capture "acpi/acpi-dmar.txt" acpidump -n DMAR
capture "acpi/acpi-tpm2.txt" acpidump -n TPM2

capture "acpi/acpi-devices.txt" bash -c '
    BASE="/sys/bus/acpi/devices"

    if [[ ! -d "$BASE" ]]; then
        echo "ACPI devices directory unavailable."
        exit 0
    fi

    for dev in "$BASE"/*; do
        [[ -d "$dev" ]] || continue

        echo "===== $(basename "$dev") ====="

        for attr in hid status modalias path adr; do
            if [[ -r "$dev/$attr" ]]; then
                printf "%s: " "$attr"
                cat "$dev/$attr"
            fi
        done

        echo
    done
'

capture "acpi/acpi-resources.txt" bash -c '
    echo "===== TPM AND ACPI MEMORY REGIONS ====="
    grep -iE "TPM|ACPI|57fff000|fed40000" /proc/iomem || true
'

# TPM

capture "tpm/tpm-sysfs-details.txt" bash -c '
    BASE="/sys/class/tpm"

    if [[ ! -d "$BASE" ]]; then
        echo "TPM sysfs class unavailable."
        exit 0
    fi

    for dev in "$BASE"/*; do
        [[ -e "$dev" ]] || continue

        echo "===== $(basename "$dev") ====="
        echo "Device: $(readlink -f "$dev")"

        if [[ -L "$dev/device/driver" ]]; then
            echo "Driver: $(readlink -f "$dev/device/driver")"
        fi

        find "$dev" -maxdepth 2 -type f -print

        echo
    done
'

capture "tpm/tpm-modules.txt" bash -c '
    echo "===== TPM MODULES ====="
    lsmod | grep -Ei "tpm|tpm_crb|tpm_tis" || true

    echo
    echo "===== TPM DRIVERS ====="

    for module in tpm tpm_crb tpm_tis; do
        echo "===== $module ====="
        modinfo "$module" 2>&1 | head -n 20
        echo
    done
'

capture "tpm/tpm-kernel-log.txt" bash -c '
    journalctl -k -b --no-pager |
    grep -iE "tpm|MSFT0101|trusted platform module" || true
'

# SECURITY

capture "security/secure-boot.txt" mokutil --sb-state

capture "security/secure-boot-variables.txt" bash -c '
    for name in SecureBoot SetupMode; do
        file=$(find /sys/firmware/efi/efivars \
            -maxdepth 1 -name "$name-*" -print -quit)

        echo "===== $name ====="

        if [[ -n "$file" ]]; then
            od -An -t u1 "$file"
        else
            echo "EFI variable unavailable."
        fi
    done
'

capture "security/kernel-lockdown.txt" cat /sys/kernel/security/lockdown
capture "security/lsm-status.txt" cat /sys/kernel/security/lsm

capture "security/kernel-security-config.txt" bash -c '
    KERNEL="$(uname -r)"
    CONFIG="/boot/config-$KERNEL"

    if [[ -r "$CONFIG" ]]; then
        grep -E "CONFIG_(SECURITY|LSM|BPF|KEXEC|LOCK_DOWN)" "$CONFIG"
    elif [[ -r /proc/config.gz ]]; then
        zcat /proc/config.gz |
        grep -E "CONFIG_(SECURITY|LSM|BPF|KEXEC|LOCK_DOWN)"
    else
        echo "Kernel security configuration unavailable."
    fi
'

# SUMMARY

if grep -Eq '(^| )(intel_iommu|iommu)=off( |$)' <<< "$CMDLINE"; then
    IOMMU="Disabled by boot parameter"

elif grep -qiE 'DMAR: IOMMU enabled|IOMMU enabled' \
    "$OUT/iommu/dmar-log.txt"; then
    IOMMU="Kernel log indicates IOMMU initialization"

elif grep -Eq '(^| )(intel_iommu|iommu)=on( |$)' <<< "$CMDLINE"; then
    IOMMU="Requested by boot parameter; initialization not confirmed"

elif [[ -d /sys/kernel/iommu_groups ]] &&
     find /sys/kernel/iommu_groups \
        -mindepth 1 -maxdepth 1 -type d -print -quit 2>/dev/null |
        grep -q .; then
    IOMMU="IOMMU groups present; initialization not independently confirmed"

else
    IOMMU="Not confirmed"
fi

{
    echo "ThinkPad P50 - System Diagnostics"
    echo "Collection date: $(date '+%Y-%m-%dT%H:%M:%S%:z')"
    echo "Kernel: $KERNEL"
    echo "IOMMU: $IOMMU"
    echo "Architecture: $(uname -m)"
    echo "Boot parameters: $CMDLINE"
    echo "Output directory: $OUT"
} > "$OUT/diagnostics-summary.txt"

# REDACT SENSITIVE IDENTIFIERS

redact_filesystem_uuids

echo "[+] Filesystem UUIDs and PARTUUIDs redacted."

echo
echo "======================================"
echo "       SYSTEM DIAGNOSTICS"
echo "======================================"
echo "Kernel: $KERNEL"
echo "IOMMU:  $IOMMU"
echo
echo "Results:"
echo "$OUT"
echo "======================================"
