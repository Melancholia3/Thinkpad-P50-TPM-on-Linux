# EXP-005 — Kernel 7.0 with Intel IOMMU in Passthrough Mode

**Date:** December 10, 2026  
**Status:** Completed, TPM initialization failure reproduced

## 1. Objective

Determine whether configuring the Intel IOMMU to use passthrough as the default DMA domain allows TPM 2.0 to initialize successfully.

The experiment was performed using kernel `7.0.0-44-generic`, with Intel VT-d explicitly enabled.

## 2. Test Environment

| Component | Configuration |
|---|---|
| Laptop | Lenovo ThinkPad P50 |
| Machine Type Model | 20EQS43008 |
| CPU | Intel Core i7-6820HQ |
| Chipset | Intel CM236 |
| BIOS | N1EETA2W, version 1.75 |
| TPM | Intel PTT, TPM 2.0 |
| Operating System | Linux Mint 22.3 |
| Ubuntu base | 24.04 |
| Kernel | 7.0.0-44-generic |
| Secure Boot | Enabled |

## 3. Boot Configuration

The following kernel parameters were used:

```text
intel_iommu=on iommu.passthrough=1
```

The captured kernel command line confirmed both parameters.

The kernel explicitly reported:

```text
DMAR: IOMMU enabled
iommu: Default domain type: Passthrough (set via kernel command line)
```

This confirms that the Intel IOMMU was initialized and that passthrough was selected as the default DMA domain type.

## 4. Observed Results

### 4.1. DMAR Initialization

The kernel initialized the Intel IOMMU and configured queued invalidation.

### 4.2. DMA Remapping Fault

The following fault was recorded:

```text
DMAR: DRHD: handling fault status reg 3
DMAR: [DMA Read NO_PASID] Request device [00:12.4]
fault addr 0x57fff000
[fault reason 0x02] Present bit in context entry is clear
```

The reported requester ID and fault address match those observed in the previous IOMMU-enabled experiments.

### 4.3. TPM Initialization Failure

The kernel reported two TPM command timeouts:

```text
tpm tpm0: Operation Timed out
tpm tpm0: Operation Timed out
tpm_crb MSFT0101:00: probe with driver tpm_crb failed with error -62
```

The TPM did not initialize successfully.

The TPM sysfs diagnostic output did not contain a registered TPM device.

### 4.4. Secure Boot

Secure Boot remained enabled.

The captured EFI variables reported:

```text
SecureBoot = 1
SetupMode = 0
```

## 5. Event Timeline

Times are measured in seconds from the beginning of the kernel boot.

| Event | Time |
|---|---:|
| Default domain set to Passthrough | 2.323998 s |
| DMAR fault from requester 00:12.4 | 2.447772 s |
| First TPM timeout | 5.674826 s |
| Second TPM timeout | 9.130778 s |
| TPM CRB probe failure | 9.130783 s |

## 6. Comparison with EXP-003

EXP-003 used the translated default DMA domain, whereas EXP-005 used passthrough.

Both experiments produced the same requester ID, fault address, fault reason, TPM timeouts, and driver probe failure.

The recorded event timelines were also nearly identical.

This indicates that changing the default DMA domain to passthrough did not prevent the observed DMAR fault or TPM initialization failure.

## 7. Result

**TPM 2.0 initialization failed with Intel IOMMU enabled and passthrough selected as the default DMA domain on kernel `7.0.0-44-generic`.**

The result shows that changing the default DMA translation mode alone is insufficient to resolve the issue.

It does not establish whether the DMAR fault directly causes the TPM timeout.

## 8. Limitations and Open Questions

- The origin and function of requester ID `00:12.4` remain unidentified.
- The relationship between the DMA fault and the TPM timeout remains unproven.
- The context entry associated with requester ID `00:12.4` has not been inspected directly.
- Passthrough mode does not disable the Intel IOMMU or eliminate the need for valid context entries.
- No definitive firmware or kernel-level root cause has been identified.

## 9. Diagnostic Evidence

Raw diagnostic output is stored in this experiment's `diagnostics/` directory.

Relevant files include:

- `diagnostics/iommu/dmar-log.txt`
- `diagnostics/iommu/dmar-tpm-timeline.txt`
- `diagnostics/iommu/iommu-groups.txt`
- `diagnostics/hardware/boot-parameters.txt`
- `diagnostics/tpm/tpm-kernel-log.txt`
- `diagnostics/security/secure-boot.txt`

## 10. Related Experiments

- EXP-001 — Kernel 6.14, IOMMU enabled.
- EXP-002 — Kernel 6.14, IOMMU disabled.
- EXP-003 — Kernel 7.0, translated DMA domain.
- EXP-004 — Kernel 7.0, IOMMU disabled.