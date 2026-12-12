# Investigation into the Interaction Between Intel VT-d (IOMMU) and TPM 2.0 on the Lenovo ThinkPad P50

**Last updated:** December 12, 2026  
**Status:** Ongoing investigation  
**Test platform:** Lenovo ThinkPad P50  
**Operating system:** Linux Mint 22.3

---

## Abstract

This document presents an investigation into a TPM 2.0 initialization failure observed when Intel VT-d (IOMMU) is enabled on a Lenovo ThinkPad P50 equipped with Intel Platform Trust Technology (PTT).

During testing, the TPM failed to initialize correctly when IOMMU was enabled, while initialization succeeded when the system was booted with the `intel_iommu=off` parameter.

The behavior was reproduced using two Linux kernel versions: `6.14.0-37-generic` and `7.0.0-44-generic`.

During boots with IOMMU enabled, a DMAR fault associated with PCI requester ID `00:12.4` was also identified. The reported DMA fault address matches the control address specified in the ACPI TPM2 table.

Although this address correspondence is a relevant observation, no causal relationship between the DMAR fault and the TPM initialization timeout has been established.

The objective of this investigation is to document the observed behavior, analyze the relevant firmware structures, and investigate a possible explanation that could allow TPM 2.0 and IOMMU to operate simultaneously.

## Introduction

Intel VT-d is an I/O virtualization technology that provides hardware-assisted DMA remapping and isolation for peripheral devices.

TPM 2.0, on the other hand, provides hardware- or firmware-based security capabilities, including protected key storage, platform integrity measurements, and cryptographic operations.

On the ThinkPad P50, TPM 2.0 functionality is provided through Intel Platform Trust Technology (PTT).

While preparing a Linux environment intended to meet the security requirements of Easy Anti-Cheat, TPM initialization was found to fail when IOMMU was enabled.

This behavior motivated an independent investigation to determine whether an incompatibility exists in the interaction between platform firmware, Intel VT-d, and the Linux TPM subsystem.

## Test Platform

### Hardware

| Component | Specification |
|---|---|
| Model | `20EQS43008` |
| Processor | Intel Core i7-6820HQ |
| Chipset | Intel CM236 |
| Dedicated GPU | NVIDIA Quadro M2000M |
| TPM | TPM 2.0 through Intel PTT |

### Firmware

| Component | Version or state |
|---|---|
| BIOS | `N1EETA2W`, version 1.75 |
| Intel Management Engine | 11.8.93.4323 |
| Secure Boot | Enabled |
| Intel PTT | Enabled |

### Software

| Component | Configuration |
|---|---|
| Distribution | Linux Mint 22.3 |
| Base system | Ubuntu 24.04 |
| Kernel 1 | `6.14.0-37-generic` |
| Kernel 2 | `7.0.0-44-generic` |
| NVIDIA driver | 580.196.07 |

## Background

During the investigation, reports involving Intel IOMMU issues on other ThinkPad P-series systems were identified.

Relevant references include:

- A Red Hat report concerning the ThinkPad P50 and P70, describing a similar error and a proposed solution. The full solution was not accessible because the relevant content was behind a paywall.
- A Linux Mint forum discussion describing similar behavior on a ThinkPad P50.
- LKML discussions concerning the ThinkPad P50s and issues associated with requester ID `00:12.4`.

These references are relevant because they indicate that IOMMU-related issues on this platform family deserve further investigation.

However, the reports concern different systems and configurations. They should not be considered proof that all these cases share the same underlying cause.

Original sources are collected in [`references.md`](references.md).

## Experimental Methodology

The investigation initially followed a comparative approach using two boot configurations:

1. Intel IOMMU enabled through `intel_iommu=on`.
2. Intel IOMMU disabled through `intel_iommu=off`.

Firmware conditions were kept constant, and the tests were repeated using two different kernel versions.

The following aspects were inspected for each configuration:

- Kernel boot parameters.
- Intel IOMMU initialization.
- Kernel DMAR messages.
- TPM device detection.
- Availability of `/dev/tpm0` and `/dev/tpmrm0`.
- TPM communication through `tpm2-tools`.

Subsequently, ACPI tables were extracted and analyzed to investigate firmware structures related to TPM, DMA remapping, and Intel platform firmware.

## Experimental Results

### Kernel Comparison

| Kernel | IOMMU | TPM Result |
|---|---|---|
| 6.14.0-37-generic | Enabled | Initialization fails |
| 6.14.0-37-generic | Disabled | Initialization succeeds |
| 7.0.0-44-generic | Enabled | Initialization fails |
| 7.0.0-44-generic | Disabled | Initialization succeeds |

The results show consistent behavior across all four tested configurations.

### DMAR Fault

With IOMMU enabled, the following kernel message was observed:

```text
DMAR: DRHD: handling fault status reg 3
DMAR: [DMA Read NO_PASID] Request device [00:12.4] fault addr 0x57fff000 [fault reason 0x02] Present bit in context entry is clear
```

The message identifies:

- Operation type: DMA Read NO_PASID.
- Requester ID: `00:12.4`.
- Reported address: `0x57fff000`.
- Fault reason: `0x02`.

The reported address matches the control address specified in the ACPI TPM2 table.

### TPM Initialization Timeout

During the same boots, messages such as the following were observed:

```text
tpm tpm0: Operation Timed out
tpm tpm0: Operation Timed out
tpm_crb MSFT0101:00: probe with driver tpm_crb failed with error -62
```

These messages indicate that TPM device initialization did not complete successfully.

The temporal correlation between these events does not establish that one directly causes the other.

### EXP-007a: Custom Kernel and DMA Alias

Following the initial experiments, a custom kernel was developed to investigate the behavior of requester ID `00:12.4`.

The modification was made in `drivers/pci/quirks.c`, using `pci_add_dma_alias()` to register requester ID `00:12.4` as a DMA alias of the Intel Management Engine Interface (MEI) device.

**Build information:**

| Component | Value |
|---|---|
| Base kernel | Ubuntu HWE `linux-hwe-7.0` |
| Base version | `7.0.0-44.44` |
| Custom kernel | `7.0.14-p50tpm` |
| Modified source file | `drivers/pci/quirks.c` |
| PCI device | `00:16.0` |
| Vendor/device ID | `8086:a13a` |
| Registered DMA alias | `00:12.4` |

During boot, the kernel confirmed that the alias had been registered:

```text
pci 0000:00:16.0: [8086:a13a]
pci 0000:00:16.0: Enabling fixed DMA alias to 12.4
pci 0000:00:16.0: Adding to iommu group 3
```

**Observed change in the DMAR fault:**

| Characteristic | EXP-001 through EXP-006 | EXP-007a |
|---|---|---|
| Requester ID | `00:12.4` | `00:12.4` |
| DMA address | `0x57fff000` | `0x57fff000` |
| Fault reason | `0x02` | `0x06` |
| Description | Present bit in context entry is clear | PTE Read access is not set |
| TPM initialization | Fails | Fails |

Registering the alias was followed by a change in the reported IOMMU fault reason, from `0x02` to `0x06`.

However, TPM initialization continued to time out, and neither `/dev/tpm0` nor `/dev/tpmrm0` became available.

This result demonstrates that the modification changed the observed IOMMU fault condition, but it does not confirm that the expected translation context or memory mapping was correctly configured.

It also does not establish that the MEI device is the physical origin of the DMA transaction.

**Status:** Alias registration confirmed; TPM initialization failure persists.

## ACPI and DMAR Analysis

### TPM2 Table

The ACPI TPM2 table contains the following relevant values:

| Field | Value |
|---|---|
| Control Address | `0x57FFF000` |
| Start Method | `0x02` |
| ACPI device | `MSFT0101:00` |

The control address matches the address reported in the DMAR fault.

Additionally, the Linux memory resource map shows:

```text
57fff000-580fffff : Reserved
  57fff000-57ffffff : MSFT0101:00
```

This confirms that the resource is associated with the TPM device identified through ACPI.

### DMAR Table

The DMAR table analysis identified DRHD and RMRR structures associated with other platform devices.

No Device Scope corresponding to requester ID `00:12.4` was found in the inspected table.

No corresponding device was found through conventional PCI enumeration or in the inspected sysfs hierarchy.

The origin of this requester ID remains undetermined.

### MENV Operation Region

During SSDT analysis, an operation region named `MENV` was identified.

Its declaration contains:

| Field | Value |
|---|---|
| Operation Region | `MENV` |
| Address | `0x57FA0F98` |
| Length | `0x000D` |

The fields `MERV`, `PTTS`, and `PTTB` appear within this region.

Their behavior and possible relationship with Intel PTT still require further investigation.

## TPM Status and Event Log

When IOMMU is disabled, the TPM device becomes available through:

- `/dev/tpm0`
- `/dev/tpmrm0`

It was also possible to query TPM properties using userspace tools.

The measured boot event log was inspected using:

```bash
sudo tpm2_eventlog \
/sys/kernel/security/tpm0/binary_bios_measurements
```

One inspection identified 145 events using SHA-1.

The presence of this event log confirms that the information was accessible during the configuration with IOMMU disabled.

No PCR modification or TPM clear operation was performed as part of these tests.

## Easy Anti-Cheat V2 Requirements for Linux

The initial context of this investigation, and the reason it was started, was the preparation of a Linux environment intended to meet the security requirements of Easy Anti-Cheat V2.

Relevant requirements for the environment under investigation include:

- Secure Boot.
- TPM 2.0.
- IOMMU enabled.
- Kernel Lockdown.
- Signed kernel modules.
- BPF LSM configuration.
- Restrictions related to kexec.

During the investigation, some of these requirements were found to be already present, while TPM initialization failed when IOMMU was enabled.

This document investigates the underlying platform behavior and does not claim that the system has successfully passed a complete Easy Anti-Cheat V2 validation.

## Discussion

The initial experiments demonstrate a reproducible correlation between enabling Intel IOMMU and TPM initialization failure under the tested configuration.

The DMAR fault associated with requester ID `00:12.4`, together with its address correspondence to the TPM2 control address, provides important evidence for further investigation.

The custom-kernel intervention provided an additional observation: after registering a DMA alias from MEI device `00:16.0`, the reported IOMMU fault reason changed from `0x02` to `0x06`.

Despite this change, TPM initialization continued to fail.

This behavior raises further questions concerning IOMMU context entries, page-table mappings, and access permissions associated with the requester ID.

Several questions remain unresolved:

- The origin of requester ID `00:12.4` has not been identified.
- The component initiating the DMA transaction has not been determined.
- A direct relationship between the DMA access and TPM initialization has not been demonstrated.
- The expected IOMMU context resulting from the alias has not been verified.
- The required memory mapping and access permissions have not been confirmed.
- It remains unclear whether the issue originates in firmware, hardware, or the interaction with the Linux kernel.

Therefore, any causal explanation must remain a hypothesis until additional evidence becomes available.

## Limitations

This investigation has several limitations:

- Testing was performed on a single ThinkPad P50.
- Only two specific kernel versions were compared in the initial experiments.
- The origin of requester ID `00:12.4` has not been identified.
- No causal relationship between the DMAR fault and the TPM timeout has been established.
- Reports from other ThinkPad systems concern different platforms and configurations.
- The custom DMA alias modification has not demonstrated that requester ID `00:12.4` physically belongs to the MEI device.
- The validity of the IOMMU context and associated page-table entries has not been verified.
- The change in fault reason from `0x02` to `0x06` does not represent a resolution of the issue.
- The behavior of the custom kernel in IOMMU passthrough mode remains to be evaluated.
- Compatibility between the custom kernel and Easy Anti-Cheat has not been tested.

The results should not be generalized to all ThinkPad systems or Linux distributions.

## Conclusions and Future Work

This investigation successfully reproduced a TPM 2.0 initialization failure when Intel IOMMU was enabled on the tested Lenovo ThinkPad P50.

A correspondence was also identified between the ACPI TPM2 control address and the address reported by a DMAR fault associated with requester ID `00:12.4`.

The ACPI analysis documented firmware structures relevant to further investigation of the interaction between firmware, DMA remapping, and TPM initialization.

Subsequently, a custom kernel was developed to register requester ID `00:12.4` as a DMA alias of MEI device `00:16.0`.

This intervention produced an observable change in the IOMMU fault reason, from `0x02` to `0x06`. However, TPM initialization continued to fail.

This result provides additional experimental evidence, but it does not establish the origin of the DMA transaction or identify the root cause of the failure.

Future work will focus on:

- Evaluating the custom kernel with IOMMU passthrough enabled.
- Investigating the IOMMU context and page-table mappings associated with the alias.
- Identifying the origin of requester ID `00:12.4`.
- Further examining AML and the `MENV` operation region.
- Investigating the interaction between the TPM CRB driver, Intel VT-d, and platform firmware.
- Determining whether a modification can allow TPM 2.0 and IOMMU to operate simultaneously without compromising system functionality.

The investigation remains ongoing, and no definitive solution has been identified.

---

## References

See [`references.md`](references.md) for the technical sources, reports, and documentation consulted during this investigation.