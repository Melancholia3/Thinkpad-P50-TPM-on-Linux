# ACPI and DMAR Analysis

**Last updated:** December 10, 2026  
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

These findings suggest that the relationship between firmware-provided device descriptions, DMA remapping, and TPM initialization deserves further investigation.

However, the available evidence does not establish that the TPM itself generated the DMA request or that the DMAR fault is the direct cause of the TPM initialization timeout.

## 7. Open Questions

The following questions remain unresolved:

- What hardware or firmware component is represented by requester ID `00:12.4`?
- Why does the IOMMU report a DMA access at the TPM2 control address?
- Is the reported DMA fault directly related to the TPM CRB initialization timeout?
- Does the `MENV` operation region participate in Intel PTT initialization?
- Is there a firmware defect or an incompatibility in the interaction between ACPI, VT-d, and the Linux kernel?
- Could additional firmware tables or AML methods explain the observed behavior?

## 8. Pending Analysis

Further investigation should focus on:

- Identifying the origin of requester ID `00:12.4`.
- Examining additional ACPI tables and AML methods.
- Investigating the `MENV` operation region and its fields.
- Comparing firmware behavior with related ThinkPad reports.
- Examining the interaction between the TPM CRB driver and IOMMU initialization.
- Determining whether the observed DMA fault and TPM timeout share a common cause.

## 9. Current Conclusion

The ACPI analysis has identified a notable address correspondence between the TPM2 control address and the DMA fault address reported by the IOMMU.

It has also identified an unresolved requester ID, `00:12.4`, which does not appear in the inspected PCI enumeration or DMAR Device Scope entries.

These findings provide useful directions for further investigation, but they are not sufficient to establish the origin of the DMA transaction or the root cause of the TPM initialization failure.