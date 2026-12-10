# Thinkpad-P50-TPM-on-Linux

## Status
#### December 10 2026
Research Started, Nor cause nor solution founded yet

## About

This repository documents a personal investigation into a potential compatibility issues between Intel VT-d (IOMMU) and TPM 2.0 (through Intel PTT) on Lenovo Thinkpad P50

On a initial investigation enabilinh IOMMY interferes with TPM initialzation on Linux Mint 22.3 wherever it was on Kernel 7.0 or kernel 6.14, this repository will show any resoults during my own personal investigation as i try to allow both technologies to work on the same enviroment

Any results or solutions will be shared with all the experiments, technical evidence, firmware analysis and findings on whoever finds this useful

## The Problem

On my personal Thinkpad P50 model mod on UEFI ver, booting on linux mint with IOMM enabled (normal boot) produced a DMAR fault associated with the PCI requester ID 00:12.4

The kernel subsequently reported TPM initialization timeouts:

```
DMAR: [DMA Read NO_PASID] Request device [00:12.4]
fault addr 0x57fff000
[fault reason 0x02] Present bit in context entry is clear

tpm tpm0: Operation Timed out
tpm_crb MSFT0101:00: probe with driver tpm_crb failed with error -62
```

This changed when i booted with intel_iommu=off on the GRUB, doing this made the TPM available again to linux

I reproduced this behaviour on Kernel 6.14.0-37 and 7.0.0-44

## Current Findings
- Issue has been only reproduced  on Linux kernel 6.14.0-37 and 7.0.0-44.
- TPM 2.0 Works only wehn IOMMU is disabled.
- DMAR fault references PCI requester ID 00:12.4, this PCI device doesn't appear in normal PCI enumeration
- The DMA fault address 0x57fff000 matches the TPM2 ACPI control access
- The TPM provides a working TCG event log only with IOMMU disabled
- There are already reports on this issue for Ubuntu distros involving P50/P70 and P50s (See [References and related resources](docs/references.md) for all the inforrmation recompiled on this investigation)

For the moment, there isn't any evidence nor proof of a confirmed cause for this error

# Test Hardware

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