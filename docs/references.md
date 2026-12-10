# References and related resources

This section collects official documentation, technical reports, community discussions, and related resources consulted during the investigation.

## 1. Official documentation

- **Lenovo BIOS Update for ThinkPad P50**  
  https://pcsupport.lenovo.com/us/en/products/laptops-and-netbooks/thinkpad-p-series-laptops/thinkpad-p50/downloads/ds106108  
  Official BIOS support and firmware updates for the ThinkPad P50.

## 2. Related reports

- **Red Hat KB 4973641: Lenovo Laptop P50 and P70 fails to completely shutdown or suspend**  
  https://access.redhat.com/kb/4973641  
  Documents shutdown and suspend problems associated with Intel IOMMU on ThinkPad P50 and P70 systems.

- **Linux Mint Forums Linux does not shutdown completely**  
  https://forums.linuxmint.com/viewtopic.php?p=2612127  
  Community report describing similar DMAR faults, TPM timeouts, and shutdown problems on another ThinkPad P50.

## 3. Linux Kernel Mailing List

- **Oliver Lin Initial ThinkPad P50s IOMMU report (June 2026)**  
  https://lkml.iu.edu/hypermail/linux/kernel/2606.2/07650.html  
  Initial report of IOMMU-related problems involving TPM, suspend, resume, and shutdown on a ThinkPad P50s.

- **Oliver Lin Investigation of requester ID 00:12.4 (July 2026)**  
  https://lkml.iu.edu/2607.3/04106.html  
  Further investigation into the unenumerated PCI requester ID `00:12.4` and its absence from the DMAR device scopes.

- **Intel Response to the Linux Kernel Mailing List discussion**  
  https://lists.openwall.net/linux-kernel/2026/07/27/203  
  Intel's response discussing the need to identify the root cause before introducing a permanent kernel workaround.

## 4. ACPI Table References

- **Debian Bug #898825: Linux image 4.16, KMS/graphics not working on Lenovo ThinkPad P50**  
  https://bugs.debian.org/cgi-bin/bugreport.cgi?bug=898825  
  Contains ACPI table metadata from a ThinkPad P50 with firmware identifier `TP-N1E`. The report provides a useful reference for comparing ACPI table signatures and firmware versions.

- **P50 OpenCore Hackintosh Configuration**  
  https://github.com/midi1996/P50-opencore-hackintosh  
  Community-maintained OpenCore configuration for the ThinkPad P50, including ACPI-related files and modifications. Useful as supplementary material for examining the platform's ACPI namespace.

- **UEFI Forum, ACPI Specification 6.6**  
  https://uefi.org/specs/ACPI/6.6/  
  Official specification describing ACPI tables, namespaces, devices, operation regions, and related firmware interfaces.

**Note:** The Debian report describes a different ThinkPad P50 firmware version (`N1EET77W 1.50`). The system investigated in this repository uses `N1EETA2W 1.75`. These references should therefore be treated as comparative material, not as evidence that both systems have identical ACPI tables.

## 5. Technical Specifications and Linux Documentation

### Intel VT-d / IOMMU

- **Intel Virtualization Technology for Directed I/O (VT-d) Architecture Specification**  
  https://cdrdv2-public.intel.com/671081/vt-directed-io-spec.pdf  
  Official Intel specification describing DMA remapping, interrupt remapping, I/O translation structures, and the hardware architecture of Intel VT-d.

### TPM 2.0

- **Trusted Computing Group, TPM 2.0 Library Specification**  
  https://www.trustedcomputinggroup.org/resources/documents/tpm-library-specification  
  Official specification defining TPM 2.0 architecture, structures, commands, and behavior.

- **TCG PC Client Platform TPM Profile (PTP) Specification**  
  https://www.trustedcomputinggroup.org/resources/documents/pc-client-platform-tpm-profile-ptp-specification  
  Defines TPM functionality and communication interfaces for PC client platforms, including hardware and firmware integration requirements.

- **TCG PC Client Specific Platform Firmware Profile Specification**  
  https://www.trustedcomputinggroup.org/resources/documents/pc-client-specific-platform-firmware-profile-specification  
  Describes platform firmware requirements for initializing and interacting with TPM 2.0 devices in PC client systems.

### Linux Kernel Documentation

- **Linux Kernel, TPM Subsystem Documentation**  
  https://docs.kernel.org/security/tpm/  
  Documentation covering the Linux TPM subsystem, TPM event logs, security, and related driver interfaces.

- **Linux Kernel, ACPI Support**  
  https://docs.kernel.org/firmware-guide/acpi/  
  Technical documentation about ACPI support in Linux, including namespace representation, device enumeration, and debugging facilities.

- **Linux Kernel, Kernel Command-line Parameters**  
  https://docs.kernel.org/admin-guide/kernel-parameters.html  
  Official reference for kernel boot parameters, including `intel_iommu=on` and `intel_iommu=off`.

## 6. Scope

These references support the investigation of Intel VT-d/IOMMU, TPM 2.0, ACPI/DMAR, and related platform behavior.

They do not establish a confirmed root cause or a definitive fix for the ThinkPad P50.