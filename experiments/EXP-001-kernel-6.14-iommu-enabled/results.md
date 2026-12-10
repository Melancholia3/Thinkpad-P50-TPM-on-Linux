# EXP-001 Kernel 6.14 with Intel IOMMU Enabled

**Date:** December 9–10, 2026 (exact execution timestamp pending log verification)  
**Status:** Completed, failure reproduced

## 1. Objective

Determine whether TPM 2.0 initialization fails when Intel VT-d/IOMMU is enabled on kernel `6.14.0-37-generic`.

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

Intel IOMMU was enabled using the kernel boot parameter:

```text
intel_iommu=on
```

## 4. Observed results

The TPM initialization failure was reproduced with IOMMU enabled.

The investigation identified the following behavior:

- TPM 2.0 did not initialize successfully.
- The TPM device nodes `/dev/tpm0` and `/dev/tpmrm0` were unavailable.
- The kernel reported a DMAR fault involving requester ID `00:12.4`.
- TPM initialization encountered command timeouts.
- The `tpm_crb` driver failed to probe.

The following messages were observed during the investigation:

```text
DMAR: DRHD: handling fault status reg 3
DMAR: [DMA Read NO_PASID] Request device [00:12.4]
fault addr 0x57fff000
[fault reason 0x02] Present bit in context entry is clear
```

```text
tpm tpm0: Operation Timed out
tpm_crb MSFT0101:00: probe with driver tpm_crb failed with error -62
```

## 5. Result

**TPM 2.0 initialization failed with Intel IOMMU enabled on kernel `6.14.0-37-generic`.**

This result is consistent with the failure subsequently reproduced on kernel `7.0.0-44-generic`.

## 6. Limitations

- The exact execution timestamp should be verified against the original logs.
- The complete original kernel log should be attached as evidence.
- The relationship between the DMAR fault and TPM initialization failure remains unproven.
- The identity and function of requester ID `00:12.4` remain unknown.

## 7. Related evidence

Additional analysis:

- `docs/acpi-analysis.md`
- `docs/status.md`
- `docs/references.md`

Raw diagnostic outputs should be stored in this experiment's `evidence/` directory.