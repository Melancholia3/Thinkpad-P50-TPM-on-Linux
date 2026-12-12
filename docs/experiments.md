# Experimental Log

**Last updated:** December 12, 2026  
**Status:** Ongoing investigation

## 1. Purpose

This document records the experiments conducted during the investigation of TPM 2.0 initialization failures associated with Intel VT-d (IOMMU) on the Lenovo ThinkPad P50.

Each experiment is assigned a unique identifier and documents its configuration, procedure, observations, and results.

The purpose is to maintain a traceable record of the investigation and distinguish experimentally confirmed observations from hypotheses.

## 2. Experimental Methodology

The investigation follows a comparative approach.

The primary variable in the initial experiments is the Intel IOMMU boot configuration:

- **Enabled:** `intel_iommu=on`
- **Disabled:** `intel_iommu=off`

Additional experiments investigate IOMMU passthrough behavior and modifications to the Linux PCI subsystem.

Other relevant conditions, such as kernel version and firmware configuration, should remain unchanged within each comparison whenever possible.

Each experiment should record:

- Experiment identifier.
- Date.
- Kernel version.
- Boot parameters.
- IOMMU configuration and domain type.
- TPM availability.
- Relevant kernel messages.
- Diagnostic files.
- Additional observations.

Experimental results are interpreted according to the available evidence. Changes in kernel messages or fault conditions do not, by themselves, establish a causal relationship.

## 3. Experiment Index

| Experiment ID | Kernel | Configuration | TPM Result |
|---|---|---|---|
| EXP-001 | 6.14.0-37-generic | IOMMU enabled | Initialization fails |
| EXP-002 | 6.14.0-37-generic | IOMMU disabled | Initialization succeeds |
| EXP-003 | 7.0.0-44-generic | IOMMU enabled | Initialization fails |
| EXP-004 | 7.0.0-44-generic | IOMMU disabled | Initialization succeeds |
| EXP-005 | 7.0.0-44-generic | IOMMU passthrough | Initialization fails |
| EXP-006 | 7.0.0-44-generic | IOMMU translated domain | Initialization fails |
| EXP-007a | 7.0.14-p50tpm | Custom DMA alias, translated domain | Initialization fails; fault reason changes |
| EXP-007 | 7.0.14-p50tpm | Custom DMA alias, passthrough mode | Pending |

## 4. Initial IOMMU Experiments

### EXP-001, Kernel 6.14, IOMMU Enabled

**Configuration:**

- Kernel: `6.14.0-37-generic`
- IOMMU: Enabled
- Boot parameter: `intel_iommu=on`

**Result:**

TPM initialization fails.

A DMAR fault associated with requester ID `00:12.4` and DMA address `0x57fff000` was observed.

The fault reason was reported as `0x02` (Present bit in context entry is clear).

TPM initialization timed out.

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
- IOMMU: Enabled
- Boot parameter: `intel_iommu=on`

**Result:**

TPM initialization fails.

A DMAR fault associated with requester ID `00:12.4` and DMA address `0x57fff000` was observed.

The fault reason was reported as `0x02`.

**Status:** Reproduced.

### EXP-004, Kernel 7.0, IOMMU Disabled

**Configuration:**

- Kernel: `7.0.0-44-generic`
- IOMMU: Disabled
- Boot parameter: `intel_iommu=off`

**Result:**

TPM initialization succeeds.

The TPM becomes accessible through the Linux device interface.

**Status:** Reproduced.

### EXP-005, Kernel 7.0, IOMMU Passthrough

**Configuration:**

- Kernel: `7.0.0-44-generic`
- IOMMU: Enabled
- Boot parameter: `iommu.passthrough=1`

**Result:**

TPM initialization fails.

The experiment indicates that enabling IOMMU passthrough through this parameter did not resolve the observed TPM initialization failure.

The DMAR fault remained present.

**Status:** Reproduced.

### EXP-006, Kernel 7.0, Translated IOMMU Domain

**Configuration:**

- Kernel: `7.0.0-44-generic`
- IOMMU: Enabled
- Boot parameters: `intel_iommu=on iommu.passthrough=0 pci=earlydump`

**Result:**

The IOMMU initialized with a translated default domain.

TPM initialization failed.

A DMAR fault associated with requester ID `00:12.4` and DMA address `0x57fff000` was observed, with fault reason `0x02`.

`pci=earlydump` was included in the boot parameters, but the raw early PCI dump was not preserved.

**Status:** Reproduced.

## 5. Custom Kernel and DMA Alias Investigation

### 5.1 Kernel Modification

Following the initial experiments, a custom kernel was built to investigate the unexplained DMA requester ID `00:12.4`.

The modification was based on the Ubuntu HWE `linux-hwe-7.0` kernel source.

**Build information:**

- Base kernel package version: `7.0.0-44.44`.
- Custom kernel version: `7.0.14-p50tpm`.
- Modified source file: `drivers/pci/quirks.c`.
- PCI device used for the fixup: Intel MEI at `00:16.0`.
- Vendor/device ID: `8086:a13a`.
- Registered DMA alias: `00:12.4`.

The modification used `pci_add_dma_alias()` through a PCI header fixup.

The intended purpose was to associate the unexplained requester ID with the MEI device so that the PCI and IOMMU subsystems could account for the alias.

This modification tests a hypothesis. It does not establish that the MEI controller is the physical origin of the DMA transaction.

The custom kernel was compiled into Debian packages. Module signing and initramfs regeneration were also performed to prepare the kernel for booting.

### 5.2 EXP-007a, Custom Kernel with DMA Alias

**Objective:**

Investigate whether registering requester ID `00:12.4` as a DMA alias of the Intel MEI device changes the observed IOMMU fault.

**Configuration:**

- Kernel: `7.0.14-p50tpm`.
- Custom PCI DMA alias: enabled.
- IOMMU: Active.
- IOMMU domain: Translated.
- PCI device: `00:16.0`.
- Registered alias: `00:12.4`.

The boot command line did not explicitly contain `intel_iommu=on`. IOMMU activation and the translated domain were verified through kernel messages.

**Observed kernel messages:**

```text
pci 0000:00:16.0: [8086:a13a]
pci 0000:00:16.0: Enabling fixed DMA alias to 12.4
pci 0000:00:16.0: Adding to iommu group 3
```

These messages confirm that the PCI subsystem registered the configured DMA alias.

**DMAR fault observation:**

The fault continued to identify requester ID `00:12.4` and DMA address `0x57fff000`.

However, the reported fault reason changed:

| Condition | Fault reason | Description |
|---|---|---|
| EXP-001 through EXP-006 | `0x02` | Present bit in context entry is clear |
| EXP-007a | `0x06` | PTE Read access is not set |

**TPM result:**

TPM initialization continued to fail with error `-62`.

Neither `/dev/tpm0` nor `/dev/tpmrm0` became available.

**Interpretation:**

The experiment confirms that the PCI subsystem registered the DMA alias and that the observed IOMMU fault reason subsequently differed from the earlier experiments.

This change is consistent with a difference in the IOMMU translation state, but does not establish that the expected context entry or memory mapping was correctly configured.

The TPM initialization failure persisted.

The experiment does not establish that the alias represents the actual physical origin of the DMA transaction.

**Status:** Alias registration confirmed; TPM initialization failure persists.

## 6. Pending Experiments

### EXP-007, Custom Kernel with DMA Alias and IOMMU Passthrough

**Objective:**

Determine whether IOMMU passthrough mode changes the behavior observed in EXP-007a.

**Planned configuration:**

- Kernel: `7.0.14-p50tpm`.
- Custom PCI DMA alias: enabled.
- IOMMU: Enabled.
- Intended boot parameters: `intel_iommu=on iommu.passthrough=1`.

**Observations to collect:**

- Effective kernel command line.
- IOMMU initialization messages.
- Default domain type.
- DMA alias registration messages.
- DMAR fault requester ID.
- DMA fault address.
- Fault reason.
- TPM initialization result.
- Availability of `/dev/tpm0` and `/dev/tpmrm0`.

**Status:** Pending.

## 7. General Observations

The initial experiments established a repeatable correlation between IOMMU configuration and TPM availability on the tested system.

With IOMMU enabled, TPM initialization fails in the tested kernel configurations.

With IOMMU disabled, TPM initialization succeeds in the tested kernel configurations.

The observed DMAR fault consistently identifies requester ID `00:12.4` and DMA address `0x57fff000` in the initial experiments.

The custom DMA alias experiment changed the reported fault reason from `0x02` to `0x06`, but did not restore TPM functionality.

These results indicate that the issue deserves further investigation at the PCI, IOMMU, ACPI, and TPM CRB driver levels.

## 8. Limitations

The experiments were conducted on a single Lenovo ThinkPad P50 with a specific firmware configuration.

The physical or firmware origin of requester ID `00:12.4` has not been established.

The custom DMA alias experiment does not prove that the expected IOMMU context entry or memory mapping is correct.

The raw PCI early dump from EXP-006 was not preserved.

The relationship between the observed DMA fault and TPM initialization timeout remains unproven.

The custom kernel has not been tested for Easy Anti-Cheat compatibility.

Further testing is required before generalizing these findings to other systems or firmware versions.

## 9. Current Conclusion

The experiments demonstrate a reproducible association between Intel IOMMU activation and TPM 2.0 initialization failure on the tested Lenovo ThinkPad P50.

Disabling IOMMU restores TPM availability in the tested configurations.

The observed DMA fault consistently identifies requester ID `00:12.4` and address `0x57fff000`.

A custom kernel experiment successfully registered a DMA alias from Intel MEI device `00:16.0` to requester ID `00:12.4`. This changed the reported IOMMU fault reason, but TPM initialization continued to fail.

The results provide evidence for further investigation of PCI DMA alias handling and IOMMU translation behavior. However, the origin of the DMA transaction and the root cause of the TPM initialization failure remain unresolved.