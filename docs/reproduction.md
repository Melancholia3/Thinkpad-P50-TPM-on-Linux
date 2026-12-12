# Reproduction Guide

**Last updated:** December 12, 2026  
**Test platform:** Lenovo ThinkPad P50  
**Operating system:** Linux Mint 22.3

## 1. Purpose

This guide describes how to reproduce the observed TPM 2.0 initialization failure when Intel VT-d (IOMMU) is enabled on the tested Lenovo ThinkPad P50 configuration.

The procedure compares two boot configurations:

- Intel IOMMU enabled.
- Intel IOMMU disabled.

The objective is to determine whether TPM initialization behavior changes when IOMMU is disabled, while keeping the remaining hardware and software configuration as consistent as possible.

**Update:** Additional Experimental procedures document the use of custom kernel builds and PCI DMA alias modifications

## 2. Test Environment

The following configuration was used during the investigation:

| Component | Configuration |
|---|---|
| Laptop | Lenovo ThinkPad P50 |
| BIOS | N1EETA2W, version 1.75 |
| TPM implementation | Intel PTT, TPM 2.0 |
| Operating system | Linux Mint 22.3 |
| Tested Kernels | 6.14.0-37-generic, 7.0.0-44-generic |
| Custom Kernel | 7.0.14-p50tpm |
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
| 7.0.0-44-generic | iommu.passthrough=1 | Initialization fails |
| 7.0.0-44-generic | iommu.passthrough=0 + pci=earlydump | Initialization fails |
| 7.0.14-p50tpm | Custom DMA alias quirk; IOMMU active | Initialization fails (Fault 0x06) |


## 8. Custom Kernel and DMA Alias Experiment

This experiment requires a custom kernel containing a PCI DMA alias quirk.

### 8.1 Kernel Modification

The custom kernel is based on the Linux 7.0 HWE kernel sources.

A modification was introduced in:

```text
drivers/pci/quirks.c
```

The quirk registers PCI requester ID `00:12.4` as a DMA alias of the Intel MEI controller at `00:16.0` (`8086:a13a`).

The purpose of this modification is to investigate whether DMA alias registration changes the IOMMU fault associated with requester ID `00:12.4`.

The exact patch must be obtained from the repository's `patches/` directory.

### 8.2 Boot and Verification

Boot the custom kernel:

```bash
uname -r
cat /proc/cmdline
```

Expected kernel version:

```text
7.0.14-p50tpm
```

Inspect the alias registration:

```bash
sudo journalctl -k -b --no-pager |
grep -iE 'fixed DMA alias|DMA alias|00:16\.0'
```

Inspect the IOMMU and DMAR messages:

```bash
sudo journalctl -k -b --no-pager |
grep -iE 'DMAR|IOMMU|00:12\.4'
```

### 8.3 Check TPM Initialization

```bash
ls -lah /dev/tpm* 2>&1

sudo journalctl -k -b --no-pager |
grep -iE 'tpm|MSFT0101'
```

If the TPM device is available:

```bash
sudo tpm2_getcap properties-fixed
```

### 8.4 Record the Results

Record:

- Custom kernel version.
- Complete kernel command line.
- DMA alias registration messages.
- IOMMU domain configuration.
- DMAR fault address and reason.
- TPM initialization messages.
- TPM device availability.

The DMA alias experiment is intended for investigation and does not constitute a confirmed workaround.


## 9. Expected Observations

When reproducing the issue with IOMMU enabled, the tested configuration produced:

- A DMAR fault associated with requester ID `00:12.4`.
- A DMA read fault at address `0x57fff000`.
- TPM initialization timeouts.
- A failed probe of the `tpm_crb` driver.

With IOMMU disabled, TPM initialization succeeds and the TPM becomes accessible through the Linux device interface.

### EXP-007a

During EXP-007a, the custom kernel registered the DMA alias.

The DMAR fault reason changed from 0x02 to 0x06, while the TPM initialization continued to fail.

These observations describe the tested system and are not guaranteed to occur on other hardware configurations.

## 10. Important Notes

- Do not modify the TPM state or clear its contents during these tests.
- Do not write directly to physical memory addresses.
- Keep the BIOS configuration unchanged between tests.
- Use the same kernel for each enabled/disabled comparison.
- Record the complete kernel logs instead of relying exclusively on filtered output.
- Do not assume that the DMAR fault is the direct cause of the TPM timeout. This relationship remains under investigation.
- The custom kernel contains an experimental PCI quirk.
- Do not assume that a change in the DMAR fault reason indicates successful DMA translation.
- Preserve the complete kernel logs for every experiment.

## 11. Limitations

- This procedure documents the behavior observed on one Lenovo ThinkPad P50 configuration.

- The results do not establish whether the issue affects every ThinkPad P50, other ThinkPad models, or other Linux distributions.

- The custom kernel build and DMA alias modification have not been validated as a general solution.
- The physical origin of requester ID 00:12.4 remains unidentified.
- The effect of the DMA alias on the relevant IOMMU page-table mappings has not been independently established.

**No definitive root cause or permanent solution has been identified.**