# Reproduction Guide

**Last updated:** December 10, 2026  
**Test platform:** Lenovo ThinkPad P50  
**Operating system:** Linux Mint 22.3

## 1. Purpose

This guide describes how to reproduce the observed TPM 2.0 initialization failure when Intel VT-d (IOMMU) is enabled on the tested Lenovo ThinkPad P50 configuration.

The procedure compares two boot configurations:

- Intel IOMMU enabled.
- Intel IOMMU disabled.

The objective is to determine whether TPM initialization behavior changes when IOMMU is disabled, while keeping the remaining hardware and software configuration as consistent as possible.

## 2. Test Environment

The following configuration was used during the investigation:

| Component | Configuration |
|---|---|
| Laptop | Lenovo ThinkPad P50 |
| BIOS | N1EETA2W, version 1.75 |
| TPM implementation | Intel PTT, TPM 2.0 |
| Operating system | Linux Mint 22.3 |
| Kernel versions | 6.14.0-37-generic, 7.0.0-44-generic |
| Firmware Secure Boot | Enabled |

The BIOS must have Intel VT-d enabled for both tests. The operating system boot parameter will determine whether Linux enables or disables IOMMU.

## 3. Requirements

Before starting, make sure that:

- Intel VT-d is enabled in the BIOS.
- TPM 2.0 / Intel PTT is enabled in the BIOS.
- Secure Boot is enabled, if reproducing the original configuration.
- The tested kernel is installed.
- You have access to the GRUB boot menu.
- `tpm2-tools` is installed if you want to test TPM functionality directly.

Avoid changing other firmware settings or adding unrelated kernel parameters during the comparison.

## 4. Initial System Checks

Before each test, identify the running kernel and current boot parameters:

```bash
echo "===== KERNEL ====="
uname -r

echo
echo "===== BOOT PARAMETERS ====="
cat /proc/cmdline

echo
echo "===== SECURE BOOT ====="
mokutil --sb-state
```

Check whether the TPM device nodes are available:

```bash
echo "===== TPM DEVICES ====="
ls -lah /dev/tpm* 2>&1

echo
echo "===== TPM SYSFS ====="
ls -lah /sys/class/tpm/
```

These checks establish the initial state of the system.

## 5. Test A, IOMMU Enabled

### 5.1 Boot Configuration

Restart the computer and access the GRUB menu.

1. Select the desired kernel.
2. Press `e` to edit its boot entry.
3. Locate the line beginning with `linux`.
4. Append the following parameter:

```text
intel_iommu=on
```

5. Boot using `Ctrl + X` or `F10`.

This is a temporary boot configuration. It does not permanently modify GRUB.

### 5.2 Verify IOMMU Initialization

After booting, inspect the kernel command line and initialization messages:

```bash
cat /proc/cmdline

sudo journalctl -k -b --no-pager |
grep -iE 'DMAR|IOMMU'
```

### 5.3 Check TPM Initialization

Inspect the TPM device nodes and kernel messages:

```bash
ls -lah /dev/tpm* 2>&1

sudo journalctl -k -b --no-pager |
grep -iE 'tpm|MSFT0101'
```

Look for TPM initialization errors, timeouts, or driver probe failures.

### 5.4 Record the Results

Save the following information:

- Kernel version.
- Boot parameters.
- IOMMU initialization messages.
- DMAR faults, if present.
- TPM device availability.
- TPM initialization errors.

## 6. Test B, IOMMU Disabled

### 6.1 Boot Configuration

Restart the computer and access GRUB again.

Repeat the same procedure, but append:

```text
intel_iommu=off
```

Keep the same kernel and firmware configuration used in Test A.

### 6.2 Verify IOMMU Configuration

Inspect the boot parameters and kernel messages:

```bash
cat /proc/cmdline

sudo journalctl -k -b --no-pager |
grep -iE 'DMAR|IOMMU'
```

### 6.3 Check TPM Initialization

Inspect the TPM device nodes:

```bash
ls -lah /dev/tpm* 2>&1

sudo journalctl -k -b --no-pager |
grep -iE 'tpm|MSFT0101'
```

If the TPM device is available, test its functionality:

```bash
sudo tpm2_getcap properties-fixed
```

The command should return TPM properties if communication with the TPM is working.

### 6.4 Check the TCG Event Log

If the security filesystem exposes the TPM event log, inspect its availability:

```bash
ls -lah /sys/kernel/security/tpm0/
```

The binary event log can be read using:

```bash
sudo tpm2_eventlog \
/sys/kernel/security/tpm0/binary_bios_measurements
```

## 7. Experimental Comparison

Repeat both tests using each installed kernel.

The following matrix represents the results obtained during this investigation:

| Kernel | IOMMU | TPM Result |
|---|---|---|
| 6.14.0-37-generic | Enabled | Initialization fails |
| 6.14.0-37-generic | Disabled | Initialization succeeds |
| 7.0.0-44-generic | Enabled | Initialization fails |
| 7.0.0-44-generic | Disabled | Initialization succeeds |

## 8. Expected Observations

When reproducing the issue with IOMMU enabled, the tested configuration produced:

- A DMAR fault associated with requester ID `00:12.4`.
- A DMA read fault at address `0x57fff000`.
- TPM initialization timeouts.
- A failed probe of the `tpm_crb` driver.

With IOMMU disabled, TPM initialization succeeds and the TPM becomes accessible through the Linux device interface.

These observations describe the tested system and are not guaranteed to occur on other hardware configurations.

## 9. Important Notes

- Do not modify the TPM state or clear its contents during these tests.
- Do not write directly to physical memory addresses.
- Keep the BIOS configuration unchanged between tests.
- Use the same kernel for each enabled/disabled comparison.
- Record the complete kernel logs instead of relying exclusively on filtered output.
- Do not assume that the DMAR fault is the direct cause of the TPM timeout. This relationship remains under investigation.

## 10. Limitations

This procedure documents the behavior observed on one Lenovo ThinkPad P50 configuration.

The results do not establish whether the issue affects every ThinkPad P50, other ThinkPad models, or other Linux distributions.

No definitive root cause or permanent solution has been identified.