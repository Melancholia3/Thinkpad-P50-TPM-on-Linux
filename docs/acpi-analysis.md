# ACPI and DMAR Analysis

**Last updated:** December 12, 2026  
**Status:** Ongoing investigation

## 1. Purpose

This document describes the ACPI firmware analysis conducted on the Lenovo ThinkPad P50 during the investigation of TPM 2.0 initialization failures associated with Intel VT-d (IOMMU).

The analysis focuses on the following ACPI structures:

- TPM2, Trusted Platform Module interface.
- DMAR, DMA Remapping Reporting Structure.
- DSDT and SSDT, Differentiated and Secondary System Description Tables.

The objective is to identify relevant firmware descriptions and investigate their possible relationship with the observed DMA fault and TPM initialization timeout.

No definitive causal relationship has been established.

## 2. Firmware Table Extraction

The ACPI tables were extracted using `acpidump`.

```bash
mkdir -p ~/acpi-diagnostic
cd ~/acpi-diagnostic

sudo acpidump -b
```

The resulting binary tables were inspected and disassembled using ACPICA's `iasl` utility.

Example:

```bash
iasl -d dsdt.dat
iasl -d ssdt1.dat
iasl -d dmar.dat
iasl -d tpm2.dat
```

The exact filenames may differ depending on the extracted table set.

The resulting ASL files were used to inspect the firmware descriptions and their relationships.

## 3. TPM2 Table

The extracted TPM2 ACPI table describes the TPM interface exposed by the system firmware.

Relevant fields:

| Field | Observed value |
|---|---|
| Control Address | `0x57FFF000` |
| Start Method | `0x02` |
| ACPI device | `MSFT0101:00` |

The TPM2 table reports `0x57FFF000` as its control address.

This address is particularly relevant because the IOMMU fault observed during TPM initialization also reports a DMA access at `0x57fff000`.

### 3.1 TPM Memory Resources

The Linux memory resource map contains the following entries:

```text
57f29000-57fbdfff : ACPI Non-volatile Storage
57fbe000-57ffdfff : ACPI Tables
57ffe000-57ffefff : System RAM
57fff000-580fffff : Reserved
  57fff000-57ffffff : MSFT0101:00
```

The resource map associates the `0x57fff000` region with the ACPI TPM device.

The observed overlap between the TPM2 control address and the reported DMA fault address is a relevant finding.

However, this does not establish which device initiated the DMA transaction or whether the fault directly causes the TPM timeout.

## 4. DMAR Table

The DMAR table describes the platform's DMA remapping hardware and associated device scopes.

The extracted DMAR table had a length of 168 bytes.

The inspected structures included:

- DRHD, DMA Remapping Hardware Definition.
- RMRR, Reserved Memory Region Reporting.

### 4.1 DRHD Structures

The inspected DRHD entries included:

| Register Base Address | Device Scope |
|---|---|
| `0xFED90000` | PCI device `00:02.0` |
| `0xFED91000` | IOAPIC and HPET |

These entries describe the remapping hardware units and their associated scopes as reported by the firmware.

### 4.2 RMRR Structures

The inspected RMRR entries included reserved memory regions associated with:

- USB controller `00:14.0`.
- Integrated graphics device `00:02.0`.

No inspected RMRR region was found to cover the address `0x57fff000`.

These entries are part of the platform's firmware-provided DMA remapping configuration.

### 4.3 Requester ID `00:12.4`

A DMAR fault was observed during boot with IOMMU enabled:

```text
DMAR: DRHD: handling fault status reg 3
DMAR: [DMA Read NO_PASID] Request device [00:12.4] fault addr 0x57fff000 [fault reason 0x02] Present bit in context entry is clear
```

The requester ID `00:12.4` is noteworthy for several reasons:

- It does not appear in normal PCI enumeration using `lspci`.
- No corresponding device was found in the inspected PCI sysfs hierarchy.
- No Device Scope entry corresponding to `00:12.4` was found in the inspected DMAR table.

These observations leave the origin of the requester ID unresolved.

The absence of a matching Device Scope entry in the inspected table does not, by itself, identify the hardware component responsible for the transaction.

### 4.4 DMA Alias Investigation (EXP-007a)

A custom kernel experiment was conducted to investigate whether registering a DMA alias for requester ID `00:12.4` would change the observed IOMMU fault.

The experiment added a PCI DMA alias from the Intel Management Engine Interface (MEI) device:

- PCI device: `00:16.0`
- Vendor/device ID: `8086:a13a`
- Alias requester ID: `00:12.4`

The kernel log confirmed that the alias was registered:

```text
pci 0000:00:16.0: Enabling fixed DMA alias to 12.4
pci 0000:00:16.0: Adding to iommu group 3
```

With this custom kernel, the observed fault changed from reason `0x02` to reason `0x06`.

The latter was reported as:

```text
PTE Read access is not set
```

The fault continued to identify the same requester ID and DMA address.

Despite this change, TPM initialization still failed with error `-62`, and no `/dev/tpm0` or `/dev/tpmrm0` device became available.

This result demonstrates that registering the alias changed the reported fault condition. However, it does not establish that the expected IOMMU context and memory mapping were correctly created, nor does it prove that the MEI device is the physical origin of the DMA transaction.

The relationship between the alias, the resulting IOMMU translation state, and the TPM initialization failure remains unresolved.

## 5. SSDT Analysis, MENV Operation Region

During SSDT inspection, an operation region named `MENV` was identified.

The inspected declaration includes:

| Field | Value |
|---|---|
| Operation Region | `MENV` |
| Address | `0x57FA0F98` |
| Length | `0x000D` |

The region contains fields named:

- `MERV`
- `PTTS`
- `PTTB`

These fields appear in a firmware region associated with Intel Management Engine and PTT-related information.

Their exact runtime behavior and relationship with TPM initialization have not yet been established.

Further AML analysis is required before drawing conclusions about their purpose.

## 6. Relationship Between Findings

The current investigation has identified the following observations:

1. The TPM2 ACPI table reports a control address of `0x57FFF000`.
2. The Linux resource map associates this address with `MSFT0101:00`.
3. A DMAR fault reports a DMA access at the same address.
4. The fault identifies requester ID `00:12.4`.
5. No corresponding PCI device or Device Scope entry was found during the inspections performed.
6. TPM initialization fails in the tested configurations when IOMMU is enabled.
7. In EXP-001 through EXP-006, the observed fault reason was `0x02`.
8. In EXP-007a, a custom kernel registered a DMA alias from MEI device `00:16.0` to requester ID `00:12.4`.
9. After registering the alias, the reported fault reason changed to `0x06`, while the DMA address and requester ID remained unchanged.
10. TPM initialization continued to fail in EXP-007a.

These findings suggest that the relationship between firmware-provided device descriptions, DMA remapping, and TPM initialization deserves further investigation.

The change in fault reason following the alias experiment is an important observation. However, it does not establish that the IOMMU translation context or memory mappings are correct.

The available evidence does not establish that the TPM itself generated the DMA request, that MEI is its physical origin, or that the DMAR fault is the direct cause of the TPM initialization timeout.

## 7. Open Questions

The following questions remain unresolved:

- What hardware or firmware component is represented by requester ID `00:12.4`?
- Why does the IOMMU report a DMA access at the TPM2 control address?
- Is the reported DMA fault directly related to the TPM CRB initialization timeout?
- Does the `MENV` operation region participate in Intel PTT initialization?
- Does the DMA alias cause the expected IOMMU context entry to be created for requester ID `00:12.4`?
- Why does the fault reason change from `0x02` to `0x06` after registering the alias?
- Is the relevant memory mapping present with the required read permissions?
- Does IOMMU passthrough mode change the behavior of the custom-kernel alias experiment?
- Is there a firmware defect or an incompatibility in the interaction between ACPI, VT-d, and the Linux kernel?

## 8. Pending Analysis

Further investigation should focus on:

- Identifying the origin of requester ID `00:12.4`.
- Examining additional ACPI tables and AML methods.
- Investigating the `MENV` operation region and its fields.
- Comparing firmware behavior with related ThinkPad reports.
- Examining the interaction between the TPM CRB driver and IOMMU initialization.
- Verifying the IOMMU context and page-table mapping associated with the aliased requester.
- Repeating the custom-kernel alias experiment with IOMMU passthrough enabled (EXP-007).
- Determining whether the observed DMA fault and TPM timeout share a common cause.

## 9. Current Conclusion

The ACPI analysis has identified a notable address correspondence between the TPM2 control address and the DMA fault address reported by the IOMMU.

It has also identified an unresolved requester ID, `00:12.4`, which does not appear in the inspected PCI enumeration or DMAR Device Scope entries.

The EXP-007a custom-kernel experiment demonstrated that registering a DMA alias from MEI device `00:16.0` changes the reported IOMMU fault reason from `0x02` to `0x06`. However, TPM initialization continues to fail.

This result provides an additional direction for investigating the relationship between PCI DMA aliases, IOMMU translation contexts, and Intel PTT initialization.

The available evidence is not sufficient to establish the physical origin of the DMA transaction, validate the resulting memory translation, or determine the root cause of the TPM initialization failure.