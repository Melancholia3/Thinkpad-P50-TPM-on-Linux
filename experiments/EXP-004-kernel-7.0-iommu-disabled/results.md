# EXP-004 Kernel 7.0 with Intel IOMMU Disabled

**Date:** December 10, 2026  
**Status:** Completed, TPM initialization successful

## 1. Objective

Determine whether disabling Intel VT-d/IOMMU allows TPM 2.0 to initialize successfully while running kernel `7.0.0-44-generic`.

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

Intel IOMMU was disabled through the kernel boot parameter:

```text
intel_iommu=off
```

## 4. Observed results

### 4.1. TPM device initialization

The TPM initialized successfully.

The following device nodes became available:

```text
/dev/tpm0
/dev/tpmrm0
```

### 4.2. TPM functionality

TPM utilities were able to communicate with the TPM device.

The TPM event log was also inspected during the investigation using:

```bash
sudo tpm2_eventlog \
/sys/kernel/security/tpm0/binary_bios_measurements
```

The event log inspection is documented separately in the investigation notes. Its original output still needs to be associated with this experiment if its execution on this exact kernel is confirmed.

### 4.3. System shutdown

The system completed shutdown successfully during the IOMMU-disabled testing.

## 5. Result

**TPM 2.0 initialized successfully with Intel IOMMU disabled on kernel `7.0.0-44-generic`.**

The availability of `/dev/tpm0` and `/dev/tpmrm0`, together with successful TPM userspace communication, confirms that the TPM subsystem was operational in this configuration.

## 6. Comparison with EXP-003

| Observation | IOMMU enabled | IOMMU disabled |
|---|---|---|
| TPM initialization | Failed | Successful |
| `/dev/tpm0` | Unavailable | Available |
| `/dev/tpmrm0` | Unavailable | Available |
| TPM userspace communication | Failed | Successful |
| System shutdown | Problems observed | Completed successfully |

## 7. Limitations

- The event log output must be associated with this experiment only after verifying its original execution context.
- The original TPM command outputs should be preserved.
- Successful TPM initialization with IOMMU disabled does not establish the root cause of the failure observed with IOMMU enabled.
- No definitive firmware or kernel-level cause has been established.

## 8. Related evidence

Additional analysis:

- `docs/acpi-analysis.md`
- `docs/status.md`
- `docs/references.md`

Raw TPM outputs, kernel logs, and configuration snapshots should be stored in this experiment's `evidence/` directory.