# EXP-007a — Intel PTT DMA Alias Quirk

**Date:** December 12, 2026  
**Status:** Completed  
**Kernel:** `7.0.14-p50tpm`  
**Platform:** Lenovo ThinkPad P50 — Intel CM236 / Skylake PCH-H

## Objective

Test whether registering a DMA alias for the Intel MEI controller could change the IOMMU fault associated with PCI requester ID `00:12.4`.

The experiment uses a custom kernel containing a PCI quirk that registers `00:12.4` as a DMA alias of the Intel MEI controller at `00:16.0` (`8086:a13a`).

The working hypothesis is that this alias may allow the IOMMU to establish a context for the requester ID involved in the observed TPM-related DMA fault.

This experiment does not establish that Intel PTT is definitively the source of the DMA request.

## Configuration

| Parameter | Value |
|---|---|
| Kernel | `7.0.14-p50tpm` |
| Kernel modification | PCI DMA alias quirk |
| Alias source device | `00:16.0` — Intel MEI (`8086:a13a`) |
| Alias requester ID | `00:12.4` |
| `iommu.passthrough` | Not specified |
| `intel_iommu` | Not explicitly specified in the kernel command line |
| TPM device | Intel PTT / TPM 2.0 |

## Kernel Modification

The experiment used a custom PCI quirk added to `drivers/pci/quirks.c`.

```c
/*
 * ThinkPad P50 (CM236/Skylake PCH-H): Intel PTT (fTPM in CSME) fetches the
 * TPM CRB command buffer at 0x57fff000 via DMA using requester ID 00:12.4.
 * That ID is not an enumerated PCI device and no DMAR RMRR covers it, so the
 * IOMMU never builds a context entry for devfn 0x94 and the read faults
 * ("Present bit in context entry is clear").
 * Alias it to the MEI controller so intel-iommu creates a context entry for it.
 */
static void quirk_skl_ptt_phantom_requester(struct pci_dev *dev)
{
	/* 0x94 == PCI_DEVFN(0x12, 4); one function only */
	pci_add_dma_alias(dev, PCI_DEVFN(0x12, 4), 1);
}
DECLARE_PCI_FIXUP_HEADER(PCI_VENDOR_ID_INTEL, 0xa13a, quirk_skl_ptt_phantom_requester);
```

**Important:** The comments above describe the original working hypothesis, not a confirmed hardware-level explanation. The experiment confirms alias registration, but does not establish that Intel PTT is definitively the origin of requester ID `00:12.4`.

### Kernel command line

The recorded command line was:

```text
BOOT_IMAGE=/boot/vmlinuz-7.0.14-p50tpm root=UUID=[REDACTED] ro quiet splash
```

Neither `intel_iommu=on` nor `iommu.passthrough=1` was explicitly present.

## Observations

### 1. Custom kernel booted successfully

The system booted using the custom kernel:

```text
7.0.14-p50tpm
```

The PCI quirk was present in the running kernel.

### 2. DMA alias registration

The kernel log confirmed that the quirk executed and registered the alias:

```text
pci 0000:00:16.0: [8086:a13a] ...
pci 0000:00:16.0: Enabling fixed DMA alias to 12.4
pci 0000:00:16.0: Adding to iommu group 3
```

No alias allocation error was observed in the captured output.

This confirms that the alias registration code executed. It does not independently prove that the aliased requester ID belongs to Intel PTT.

### 3. IOMMU fault

The observed fault was:

```text
DMAR: [DMA Read NO_PASID] Request device [00:12.4] fault addr 0x57fff000 [fault reason 0x06] PTE Read access is not set
```

The TPM initialization still timed out:

```text
tpm tpm0: Operation Timed out
tpm_crb MSFT0101:00: probe ... failed with error -62
```

The TPM device nodes were not available:

```text
/dev/tpm0
/dev/tpmrm0
```

### 4. Comparison with previous experiments

| Observation | Previous tests | EXP-007a |
|---|---|---|
| Requester ID | `00:12.4` | `00:12.4` |
| DMA address | `0x57fff000` | `0x57fff000` |
| Fault reason | `0x02` — Present bit in context entry is clear | `0x06` — PTE Read access is not set |
| TPM initialization | Failed | Failed |
| TPM device nodes | Not available | Not available |

The fault reason changed from `0x02` to `0x06` after introducing the DMA alias quirk.

## Interpretation

The change in the DMAR fault reason is consistent with a change in the IOMMU translation state for requester ID `00:12.4`.

In particular:

- Fault reason `0x02` indicated that the context entry was not present.
- Fault reason `0x06` indicated that the page-table entry did not grant read access.

This is consistent with the alias allowing the IOMMU to reach a later stage of address translation, where the requested memory mapping is still unavailable or lacks the required permissions.

However, this interpretation remains provisional. The observations do not prove that the alias alone caused the change, nor do they establish the physical origin of the DMA request.

## Result

**The DMA alias quirk executed successfully, but TPM initialization still failed.**

The observed DMAR fault changed from a missing context entry (`0x02`) to a page-table read-permission fault (`0x06`).

This is a meaningful change in the observed failure mode, but it is not a successful TPM initialization and does not yet demonstrate a complete solution.

## Limitations

- The raw PCI early-boot state was not collected as part of this experiment.
- `intel_iommu=on` was not explicitly specified in the recorded command line.
- `iommu.passthrough=1` was not enabled.
- The experiment does not independently identify the hardware origin of requester ID `00:12.4`.
- No successful TPM command or TPM device-node initialization was observed.
- The change in fault reason is correlated with the quirk being enabled, but causality has not been established.

## Next Step

Run the next experiment using the same custom kernel and quirk, changing only the IOMMU boot parameters:

```text
intel_iommu=on iommu.passthrough=1
```

Verify the effective kernel command line, IOMMU domain mode, alias registration, DMAR fault, and TPM device availability.

The purpose is to determine whether passthrough mode changes the remaining page-table fault or allows TPM initialization to complete.