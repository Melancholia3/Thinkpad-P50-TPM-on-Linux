# EXP-002 Kernel 6.14 with Intel IOMMU Disabled

**Date:** December 9–10, 2026 (exact execution timestamp pending log verification)  
**Status:** Completed, TPM initialization successful

## 1. Objective

Determine whether disabling Intel VT-d/IOMMU allows TPM 2.0 to initialize successfully on kernel `6.14.0-37-generic`.

## 2. Test environment

| Component | Configuration |
|---|---|
| Laptop | Lenovo ThinkPad P50 |
| Machine Type Model | 20EQS43008 |
| CPU | Intel Core i7-6820HQ |
| Chipset | Intel CM236 |
| BIOS | N1EETA2W, version 1.75 |
| Intel Management Engine | 11.8.93.4323 |
| TPM | Intel PTT, TPM 2.0 |
| Operating System | Linux Mint 22.3 |
| Ubuntu base | 24.04 |
| Kernel | 6.14.0-37-generic |
| NVIDIA driver | 580.196.07 |
| Secure Boot | Enabled |

## 3. Configuration

Intel IOMMU was disabled using the kernel boot parameter:

```text
intel_iommu=off
```

## 4. Observed results

The TPM initialized successfully with IOMMU disabled.

The following device nodes became available:

```text
/dev/tpm0
/dev/tpmrm0
```

TPM userspace communication was restored.

The TPM subsystem was able to expose the device to userspace, allowing TPM utilities to communicate with the hardware.

## 5. Result

**TPM 2.0 initialization succeeded with Intel IOMMU disabled on kernel `6.14.0-37-generic`.**

This result provides the control condition for comparison with EXP-001.

## 6. Comparison with EXP-001

| Observation | IOMMU enabled | IOMMU disabled |
|---|---|---|
| TPM initialization | Failed | Successful |
| `/dev/tpm0` | Unavailable | Available |
| `/dev/tpmrm0` | Unavailable | Available |
| TPM userspace communication | Failed | Successful |

## 7. Limitations

- Original TPM command outputs should be attached as evidence.
- The exact execution timestamp should be verified.
- Successful TPM initialization with IOMMU disabled does not establish the cause of the failure observed in EXP-001.
- No definitive firmware or kernel-level cause has been identified.

## 8. Related evidence

Additional analysis:

- `docs/acpi-analysis.md`
- `docs/status.md`
- `docs/references.md`

Raw TPM outputs and kernel logs should be stored in this experiment's `evidence/` directory.