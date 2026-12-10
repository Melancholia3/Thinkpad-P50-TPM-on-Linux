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

## 4. Notes on related hardware

The ThinkPad P50s reports are included as related research, not as direct evidence that the ThinkPad P50 has the same root cause. The P50 and P50s are different models.

Likewise, similar DMAR fault messages do not necessarily imply identical hardware behavior or firmware defects.

## 5. Scope

These references support the investigation of Intel VT-d/IOMMU, TPM 2.0, ACPI/DMAR, and related platform behavior.

They do not establish a confirmed root cause or a definitive fix for the ThinkPad P50.