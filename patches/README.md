# Kernel Patches

This directory contains experimental Linux kernel patches developed during the investigation of TPM 2.0 initialization failures when Intel VT-d (IOMMU) is enabled on the Lenovo ThinkPad P50.

## Available Patches

| Patch | Description | Status |
|---|---|---|
| `0001-pci-add-thinkpad-p50-ptt-dma-alias.patch` | Experimental DMA alias for requester ID `00:12.4`, associated with Intel MEI `00:16.0` (`8086:a13a`). | Present on [patches](/patches/0001-pci-add-thinkpad-p50-ptt-dma-alias.patch) |

## Experimental Status

The DMA alias modification was tested in a custom kernel based on Ubuntu's `linux-hwe-7.0` source package (`7.0.0-44.44`).

For EXP-007a, the modification changed the observed DMAR fault reason from `0x02` to `0x06` with the default IOMMU traslation , the TPM initialization failure persisted.

For EXP-007 (pending) the custom kernel with run with `intel_iommu=on iommu.passthrough=1` to check status

This result does not establish the physical origin of the DMA transaction or prove that the resulting IOMMU context and memory mappings were correct.

## Compatibility and Limitations

- These patches are experimental and hardware-specific.
- They have only been investigated on a Lenovo ThinkPad P50.
- They are not intended for production use.
- TPM initialization and IOMMU behavior may differ across firmware and kernel versions.
- Compatibility with Easy Anti-Cheat has not been established.

## Related Upstream Discussion

A patch for the ThinkPad P50s disabling the Intel IOMMU via DMI was discussed on the Linux IOMMU list (kernel.org bugzilla 221674). This work explores an alternative that keeps the IOMMU enabled.

## Reproducibility

Each published patch should include its exact source diff, target kernel version, application instructions, and relevant experiment references.

See [`docs/experiments/`](docs/experiments/) for experimental procedures and results.