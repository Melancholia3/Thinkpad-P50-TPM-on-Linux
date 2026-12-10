# EXP-003 Kernel 7.0 with Intel IOMMU Enabled

**Date:** December 10, 2026  
**Status:** Completed, failure reproduced

## 1. Objective

Determine whether the TPM 2.0 initialization failure occurs when Intel VT-d/IOMMU is enabled while running kernel `7.0.0-44-generic`.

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
| Kernel | 7.0.0-44-generic |
| NVIDIA driver | 580.196.07 |
| Secure Boot | Enabled |

## 3. Configuration

Intel IOMMU was enabled through the kernel boot parameter:

```text
intel_iommu=on
```

## 4. Observed results

### 4.1. DMAR fault

The kernel reported the following DMA remapping fault:

```text
DMAR: DRHD: handling fault status reg 3
DMAR: [DMA Read NO_PASID] Request device [00:12.4]
fault addr 0x57fff000
[fault reason 0x02] Present bit in context entry is clear
```

The reported requester ID was `00:12.4`.

### 4.2. TPM initialization failure

The TPM driver reported repeated timeouts:

```text
tpm tpm0: Operation Timed out
tpm tpm0: Operation Timed out
tpm_crb MSFT0101:00: probe with driver tpm_crb failed with error -62
```

The TPM device failed to initialize successfully.

### 4.3. TPM device availability

The expected TPM character devices were not available:

- `/dev/tpm0`
- `/dev/tpmrm0`

## 5. Additional observations

- The DMAR fault references requester ID `00:12.4`.
- The fault address is `0x57fff000`.
- This address matches the TPM2 ACPI Control Address identified in the firmware tables.
- The requester ID `00:12.4` does not appear in the normal PCI enumeration.
- No corresponding Device Scope was found in the inspected DMAR table.
- Shutdown problems were also observed with IOMMU enabled.

These observations establish a correlation between the IOMMU-enabled configuration, the DMAR fault, and TPM initialization failure. They do not establish a definitive causal relationship.

## 6. Result

**TPM 2.0 initialization failed with Intel IOMMU enabled on kernel `7.0.0-44-generic`.**

The observed failure includes a DMAR fault involving requester ID `00:12.4`, followed by TPM command timeouts and failure of the `tpm_crb` driver probe.

## 7. Limitations

- The origin and function of requester ID `00:12.4` remain unidentified.
- The relationship between the DMAR fault and the TPM timeout has not been proven.
- No definitive firmware or kernel-level cause has been established.
- Original diagnostic logs should be preserved alongside this report.

## 8. Related evidence

See:

- `docs/acpi-analysis.md`
- `docs/status.md`
- `docs/references.md`

Raw kernel logs and additional diagnostic outputs should be stored in the corresponding experiment evidence directory.