# Experimental Log

**Last updated:** December 10, 2026  
**Status:** Ongoing investigation

## 1. Purpose

This document records the experiments conducted during the investigation of TPM 2.0 initialization failures associated with Intel VT-d (IOMMU) on the Lenovo ThinkPad P50.

Each experiment is assigned a unique identifier and documents its configuration, procedure, observations, and results.

The purpose is to maintain a traceable record of the investigation and distinguish experimentally confirmed observations from hypotheses.

## 2. Experimental Methodology

The investigation follows a comparative approach.

The primary variable is the Intel IOMMU boot configuration:

- **Enabled:** `intel_iommu=on`
- **Disabled:** `intel_iommu=off`

Other relevant conditions, such as the kernel version and firmware configuration, should remain unchanged within each comparison.

Each experiment should record:

- Experiment identifier.
- Date.
- Kernel version.
- Boot parameters.
- IOMMU configuration.
- TPM availability.
- Relevant kernel messages.
- Diagnostic files.
- Additional observations.

## 3. Experiment Index

| Experiment ID | Kernel | IOMMU | TPM Result |
|---|---|---|---|
| EXP-001 | 6.14.0-37-generic | Enabled | Initialization fails |
| EXP-002 | 6.14.0-37-generic | Disabled | Initialization succeeds |
| EXP-003 | 7.0.0-44-generic | Enabled | Initialization fails |
| EXP-004 | 7.0.0-44-generic | Disabled | Initialization succeeds |

These experiments establish the initial comparison matrix.

## 4. Experiment Records

### EXP-001, Kernel 6.14, IOMMU Enabled

**Configuration:**

- Kernel: `6.14.0-37-generic`
- IOMMU: Enabled
- Boot parameter: `intel_iommu=on`

**Result:**

TPM initialization fails.

A DMAR fault associated with requester ID `00:12.4` and TPM initialization timeouts were observed.

**Status:** Reproduced.

### EXP-002, Kernel 6.14, IOMMU Disabled

**Configuration:**

- Kernel: `6.14.0-37-generic`
- IOMMU: Disabled
- Boot parameter: `intel_iommu=off`

**Result:**

TPM initialization succeeds.

The TPM becomes accessible through the Linux device interface.

**Status:** Reproduced.

### EXP-003, Kernel 7.0, IOMMU Enabled

**Configuration:**

- Kernel: `7.0.0-44-generic`
- I