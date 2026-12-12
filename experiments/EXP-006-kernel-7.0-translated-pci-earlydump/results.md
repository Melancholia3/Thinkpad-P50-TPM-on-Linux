# EXP-006 — IOMMU Translated Domain with PCI Early Dump

**Date:** December 2026  
**Platform:** Lenovo ThinkPad P50 (20EQS43008)  
**Operating System:** Linux Mint 22.3  
**Kernel:** 7.0.0-44-generic  
**Status:** Completed

## 1. Objective

Determine whether the TPM initialization failure persists when Intel VT-d (IOMMU) is explicitly enabled and configured to use a translated DMA domain.

This experiment also included the `pci=earlydump` kernel parameter to request early PCI configuration-space information during boot.

## 2. Boot Configuration

The following kernel parameters were used:

```text
intel_iommu=on iommu.passthrough=0 pci=earlydump
```

The resulting system logs confirmed that the IOMMU was active and that the tested device was operating under a translated domain.

## 3. Observed Results

### 3.1 IOMMU Status

- IOMMU was active.
- The observed DMA domain was `Translated`.
- The TPM initialization failure persisted.

### 3.2 DMAR Fault

The kernel continued reporting a DMA read fault associated with requester ID `00:12.4`.

The observed fault reason was:

```text
[fault reason 0x02] Present bit in context entry is clear
```

The reported DMA address remained:

```text
0x57fff000
```

### 3.3 TPM Initialization

The TPM failed to initialize successfully.

The kernel reported a TPM CRB initialization timeout, with error `-62`.

The following device nodes were unavailable:

```text
/dev/tpm0
/dev/tpmrm0
```

## 4. PCI Early Dump

The `pci=earlydump` parameter was included in the boot configuration to obtain early PCI configuration-space information.

However, the raw early dump output was not preserved.

Consequently, this experiment cannot provide a reproducible PCI configuration-space record for further analysis.

## 5. Results Summary

| Observation | Result |
|---|---|
| `intel_iommu=on` | Enabled |
| `iommu.passthrough=0` | Enabled |
| IOMMU domain | Translated |
| Requester ID | `00:12.4` |
| DMA fault address | `0x57fff000` |
| Fault reason | `0x02` |
| TPM initialization | Failed |
| TPM device nodes | Unavailable |
| Raw PCI early dump | Not preserved |

## 6. Interpretation

The experiment confirms that the TPM initialization failure persists with Intel VT-d enabled and a translated DMA domain.

The DMAR fault continued to reference requester ID `00:12.4` and address `0x57fff000`.

The reported fault reason indicates that the IOMMU could not find a present context entry for the requester at the time of the fault.

These observations are consistent with the earlier experiments, but they do not establish the physical origin of the DMA transaction or prove a direct causal relationship between the fault and the TPM initialization timeout.

The missing raw PCI early dump limits further investigation of the device configuration at boot time.

## 7. Limitations

- Raw `pci=earlydump` output was not preserved.
- No successful TPM initialization occurred under this configuration.
- The physical origin of requester ID `00:12.4` remains unidentified.
- No valid IOMMU context or DMA mapping for the requester was independently verified.

## 8. Conclusion

EXP-006 reproduced the TPM initialization failure with Intel VT-d explicitly enabled and `iommu.passthrough=0`.

The system operated in a translated IOMMU domain, but the DMAR fault associated with requester ID `00:12.4` persisted.

The experiment did not identify a root cause or provide a solution.

Further investigation of the requester ID, IOMMU context configuration, and DMA memory mappings is required.

## 9. Related Documentation

- [Experimental Log](../../docs/experiments.md)
- [ACPI and Firmware Analysis](../../docs/acpi-analysis.md)
- [Main Investigation (English)](../../docs/investigation-en.md)
- [Reproduction Guide](../../docs/reproduction.md)