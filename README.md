# ThinkPad-P50-TPM-on-Linux

Indie investigation into why VT-d fails on the Lenovo Thinkpad P50 in linux 

## Status
### Last Updated: December 12 2026
Fault reason for TPM changed thanks to custom kernel (See [more detailed status](docs/status.md) )
The investigation is stil ongoing

## About

This repository documents a personal investigation into a potential compatibility issue between Intel VT-d (IOMMU) and TPM 2.0 (through Intel PTT) on Lenovo ThinkPad P50

On a initial investigation enabiling IOMMU appears to interfere with TPM initialzation on Linux Mint 22.3 wherever running Kernel 7.0.0-44 or kernel 6.14.0-37, this repository will show any results during my own personal investigation as I try to allow both technologies to work on the same enviroment

Any results or solutions will be shared with all the experiments, technical evidence, firmware analysis and findings for anyone who finds this useful

## The Problem

On my own ThinkPad P50 model 20EQS43008 on UEFI N1EETA2W, booting into linux mint with IOMMU enabled (normal boot) produced a DMAR fault associated with the PCI requester ID 00:12.4

The kernel subsequently reported TPM initialization timeouts:

```
DMAR: [DMA Read NO_PASID] Request device [00:12.4]
fault addr 0x57fff000
[fault reason 0x02] Present bit in context entry is clear

tpm tpm0: Operation Timed out
tpm_crb MSFT0101:00: probe with driver tpm_crb failed with error -62
```

This changed when i booted with intel_iommu=off thorug GRUB, doing this made the TPM available again to linux

I reproduced this behaviour on Kernel 6.14.0-37 and 7.0.0-44

## Current Findings
- Issue has been only reproduced on Linux kernel 6.14.0-37, 7.0.0-44 and a custom kernel 7.0.14-p50tpm (see [Patches](/patches/README.md)).
- TPM 2.0 initialize only when IOMMU is disabled in the tested configurations
- DMAR fault references PCI requester ID 00:12.4, this PCI device doesn't appear in normal PCI enumeration
- The TPM and its TCG event log were accessible when IOMMU was disabled.
- The reported DMA fault address 0x57fff000 matches the TPM2 ACPI control address.
- During testing, the TPM and its TCG event log were accessible only when IOMMU was disabled.
- Related reports involving ThinkPad P50, P70, and P50s systems have been identified. (See [References and related resources](docs/references.md) for all the inforrmation recompiled on this investigation)

For the moment, there isn't any evidence nor proof of a confirmed cause for this error

Experimental DMA Alias Investigation

An experimental kernel modification was introduced in drivers/pci/quirks.c, registering requester ID 00:12.4 as a DMA alias of the Intel MEI controller at 00:16.0 (8086:a13a).

The modification was tested in a custom kernel based on Ubuntu's linux-hwe-7.0 source package.

Observed results:

The kernel confirmed registration of the DMA alias.

The observed DMAR fault reason changed from 0x02 to 0x06.

The TPM initialization failure persisted.

The TPM device remained unavailable.

This experiment demonstrated a change in the observed IOMMU fault behavior, but did not establish that a valid IOMMU context or memory mapping had been created.

It also does not prove that the Intel MEI controller is the physical origin of the DMA transaction.

[See Experimental Log](/experiments/) and [ACPI Analysis.](/docs/acpi-analysis.md)

## Test Hardware

As my personal machine is the one utilized on this, it might change on other revisions of the Px0 family of laptops

| Component | Configuration |
|---|---|
| Laptop | Lenovo ThinkPad P50 |
| Machine Type / Model | 20EQS43008 |
| Platform | Intel Skylake |
| Chipset | Intel CM236 |
| CPU | Intel Core i7, 6th generation |
| Dedicated GPU | NVIDIA Quadro M2000M |
| TPM | Intel PTT — TPM 2.0 |
| BIOS | N1EETA2W, version 1.75 |
| Intel Management Engine | 11.8.93.4323 |

## Disclaimer

Disclaimer

This is an independent research project. It is not affiliated with or endorsed by Lenovo, Intel, Ubuntu, or Linux Mint.

No definitive solution has been identified yet. Findings and hypotheses are subject to further testing.

## License

- Documentation; CC0

See LICENSE-DOCS and LICENSE-CODE for details.