# Status

**Last Updated:** December 12, 2026
**Status:** Ongoing investigation

## Overview

This document summarizes the current state of my investigation into the interaction between IOMMU and TPM 2.0 initialization on the ThinkPad P50 running Linux Mint 22.3

No definitive root cause or solution has been identified yet

## Observations

- The TPM 2.0 device (MSFT0101:00) is detected through ACPI.

- TPM initialization fails when Intel IOMMU is enabled in the tested configurations.

- TPM initialization succeeds when booting with intel_iommu=off.

- The issue has been reproduced with kernels 6.14.0-37-generic and 7.0.0-44-generic.

- A DMAR fault is reported for PCI requester ID 00:12.4.

- The requester ID 00:12.4 does not appear in normal PCI enumeration or the inspected sysfs device hierarchy.

- The reported DMA fault address (0x57fff000) matches the TPM2 ACPI control address.

- The TPM and its TCG event log are accessible when IOMMU is disabled.

- Related reports involving ThinkPad P50, P70, and P50s systems have been identified.

## Experimental Results

As an initial test, to verify that the TPM module itself was working on Linux, I tried to disable IOMMU as a initial test,  the following results were obtained

| Kernel | IOMMU Config | TPM Result |
| --- | --- | --- |
|6.14.0-37-generic | Enabled | Initialization fails |
|6.14.0-37-generic | Disabled | Initialization succeeds |
|7.0.0-44-generic | Enabled | Initialization fails |
|7.0.0-44-generic | Disabled | Initialization succeeds |
|7.0.0-44-generic | iommu.passthrough=1 | Initialization fails |
|7.0.0-44-generic | iommu.passthrough=0 + pci=earlydump | Initialization fails |
|7.0.14-p50tpm | Custom DMA alias quirk | Initialization fails (Fault 0x06) |

**Update December 12** When working with the test kernel the fault changed its opcode from 0x02 to 0x06 

## ACPI and DMAR Investigation

The following findings have been documented:

- The ACPI TPM2 table reports a control address of `0x57FFF000`.
- The DMAR table contains DRHD and RMRR entries for other devices.
- No Device Scope entry corresponding to PCI requester ID `00:12.4` was found in the inspected DMAR table.
- The SSDT contains an operation region named `MENV`, with fields associated with Intel Management Engine and PTT-related information.
- The address `0x57FFF000` also appears in the Linux memory resource map, associated with `MSFT0101:00`.
- In EXP-001 through EXP-006, the DMAR fault is reported as `DMA Read NO_PASID`, with fault reason `0x02` (Present bit in context entry is clear).

The relationship between these ACPI structures and the observed DMA fault remains unresolved.

## Custom Kernel and DMA Alias Investigation

A custom kernel based on Linux 7.0.0-44 was built with a PCI DMA alias quirk added to `drivers/pci/quirks.c`.

The quirk registers PCI requester ID `00:12.4` as a DMA alias of the Intel Management Engine Interface (MEI) controller at `00:16.0` (`8086:a13a`).

### EXP-007a Observations

The running custom kernel was identified as:

```text
7.0.14-p50tpm
```

The kernel log confirmed that the quirk executed:

```text
pci 0000:00:16.0: Enabling fixed DMA alias to 12.4
pci 0000:00:16.0: Adding to iommu group 3
```

After applying the quirk, the DMAR fault changed:

**Previous fault:**

```text
fault reason 0x02
Present bit in context entry is clear
```

**EXP-007a fault:**

```text
fault reason 0x06
PTE Read access is not set
```

The requester ID (`00:12.4`) and DMA fault address (`0x57fff000`) remained the same.

Despite this change, TPM initialization continued to fail with a timeout:

```text
tpm_crb MSFT0101:00: probe ... failed with error -62
```

### Interpretation

The change from fault reason `0x02` to `0x06` is consistent with a change in the IOMMU translation state following DMA alias registration.

However, this observation does not prove that the alias established the intended context, that the DMA request originates from Intel PTT, or that the remaining fault is the only cause of the TPM initialization failure.

The experiment changed the observed fault reason but did not restore TPM functionality.

### Limitations

- The physical origin of requester ID `00:12.4` remains unidentified.
- The effect of the alias on the IOMMU context and page-table mappings has not been independently verified.
- The TPM still fails to initialize.
- The custom kernel's Secure Boot and module-signing requirements introduce additional reproducibility considerations.


## Evidence and Reproducibility

Diagnostic information has been collected using several Linux tools and system interfaces, including:

- `lspci` and PCI sysfs for device enumeration.
- Kernel logs through `journalctl`.
- ACPI table extraction using `acpidump`.
- ACPI table disassembly using ACPICA `iasl`.
- TPM utilities from `tpm2-tools`.
- IOMMU group and kernel configuration inspection.
- Secure Boot and kernel security configuration checks.

The diagnostic collection script is available at:

```text
scripts/collect-experiment.sh
```

Experimental evidence is organized by experiment and diagnostic category.

### Evidence Limitations

- The raw PCI early-boot dump from EXP-006 was not preserved.
- The DMA alias registration message from EXP-007a was observed in the terminal output and should be retained as a separate diagnostic artifact.
- The exact hardware or firmware origin of requester ID `00:12.4` remains unidentified.
- The custom kernel modification and build procedure still require complete publication documentation.

These limitations must be considered when interpreting the experimental results and attempting to reproduce them on other systems.


## Open Questions

- What hardware or firmware component is associated with requester ID 00:12.4?

- Why does the IOMMU report a DMA fault at the TPM2 control address?

- Is the fault directly related to the TPM initialization timeout?

- Is the behavior caused by a firmware defect, a hardware limitation, or a Linux kernel interaction?

- Can TPM 2.0 and Intel VT-d operate simultaneously on this system without errors?

## Pending 

- Continue analyzing the ACPI tables and AML methods.

- Investigate the origin of requester ID 00:12.4.

- Compare additional kernel configurations and boot parameters.

- Examine the relationship between IOMMU initialization, TPM CRB initialization, and firmware behavior.

- Look for a reproducible solution that allows TPM 2.0 and IOMMU to operate simultaneously.

## Current Conclusion

So far, this investigation has established a reproducible correlation between Intel IOMMU operation and TPM initialization failure on the tested ThinkPad P50 configurations.

The experiments also identified a recurring DMAR fault involving PCI requester ID 00:12.4 and DMA address 0x57fff000.

A custom kernel experiment introduced a DMA alias between the Intel MEI controller (00:16.0) and requester ID 00:12.4. Following this modification, the reported DMAR fault reason changed from 0x02 to 0x06, but TPM initialization continued to fail.

This change represents an observable difference in IOMMU fault behavior, not a confirmed solution or proof of the underlying hardware mechanism.

The available evidence does not yet establish a direct causal relationship between the DMAR fault and the TPM initialization timeout.

Further investigation is required to identify the origin of the DMA request, understand the relevant IOMMU mappings, and determine whether TPM 2.0 and Intel VT-d can operate simultaneously on this platform.