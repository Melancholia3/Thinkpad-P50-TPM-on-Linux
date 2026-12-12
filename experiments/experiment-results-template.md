# EXP-[NNN] — [Experiment Title]

**Date:** [YYYY-MM-DD]  
**Time:** [HH:MM:SS and timezone]  
**Status:** [Planned / Completed / Incomplete / Repeated]  
**Result:** [Brief outcome, or Not yet determined]  
**Related experiments:** [EXP-XXX, EXP-YYY, or None]

---

## 1. Objective

[Describe the single question this experiment is intended to answer. State the variable being tested and what is being held constant.]

## 2. Test Environment

| Component | Configuration |
|---|---|
| Laptop | Lenovo ThinkPad P50 |
| Machine Type Model | 20EQS43008 |
| CPU | Intel Core i7-6820HQ |
| Chipset | Intel CM236 |
| BIOS | [Version and release date] |
| TPM implementation | Intel PTT, TPM 2.0 |
| Operating system | Linux Mint [version] |
| Ubuntu base | [Version] |
| Kernel | [Full kernel version, e.g. 7.0.0-44-generic] |
| Secure Boot | [Enabled / Disabled / Unknown] |

[Record any hardware or software differences from the other experiments. If there are none, write "No known differences.".]

## 3. Experimental Configuration

### 3.1. Boot parameters

Exact command line captured from `/proc/cmdline`:

```text
[Paste the complete command line here. Redact filesystem UUIDs and other private identifiers.]
```

### 3.2. IOMMU configuration

| Parameter | Value |
|---|---|
| Intel IOMMU requested | [Enabled / Disabled / Not explicitly specified] |
| Boot parameter | [Exact parameter, or None] |
| Default DMA domain requested | [Translated / Passthrough / Not specified] |
| Default DMA domain reported by kernel | [Translated / Passthrough / Not reported] |
| IOMMU initialization reported by kernel | [Yes / No / Unclear] |

### 3.3. Other configuration changes

[List any additional kernel parameters, firmware settings, module options, or configuration changes. Write "None" if no other changes were made.]

## 4. Procedure

1. [Describe how the system was booted and which kernel entry was selected.]
2. [Record how the experimental parameters were applied.]
3. [Record the checks performed to verify the active configuration.]
4. [Describe the diagnostic commands or collection script that was run.]
5. [Record any additional actions needed to reproduce the experiment.]

**Diagnostic collection command:**

```bash
[Paste the exact command used to collect the diagnostics.]
```

## 5. Observations and Results

Record observations from captured output. Do not infer a cause in this section. If an item was not checked or the information is unavailable, state that explicitly.

### 5.1. IOMMU and DMAR

**IOMMU initialization:** [Observed result]  
**Default DMA domain:** [Observed result]  
**Interrupt remapping:** [Observed result / Not checked]  
**Other relevant DMAR messages:** [Observed result / None]

Relevant kernel output:

```text
[Paste exact relevant lines, or write "No relevant messages captured."]
```

### 5.2. DMA faults

| Field | Observed value |
|---|---|
| Fault reported | [Yes / No] |
| Requester ID | [PCI requester ID / Not reported] |
| Fault address | [Address / Not reported] |
| Fault reason | [Exact kernel description / Not reported] |
| PASID status | [Value / Not reported] |

Relevant kernel output:

```text
[Paste exact relevant lines, or write "No DMA fault captured."]
```

### 5.3. TPM initialization

| Check | Result |
|---|---|
| TPM ACPI device (`MSFT0101:00`) present | [Yes / No / Unknown] |
| TPM driver probe | [Success / Failure / Not observed] |
| TPM kernel device registered | [Yes / No / Unknown] |
| `/dev/tpm0` present | [Yes / No / Not checked] |
| `/dev/tpmrm0` present | [Yes / No / Not checked] |
| TPM userspace communication | [Success / Failure / Not tested] |

Relevant kernel output:

```text
[Paste exact TPM-related lines, or write "No TPM messages captured."]
```

### 5.4. Security and boot measurements

| Check | Result |
|---|---|
| Secure Boot | [Enabled / Disabled / Unknown] |
| SetupMode | [0 / 1 / Not available] |
| Kernel Lockdown | [Mode / Not available] |
| Loaded LSMs | [Relevant values / Not collected] |
| TPM event log | [Available / Unavailable / Not checked] |

[Record only the security information relevant to this experiment.]

### 5.5. Other system behavior

[Record relevant observations such as shutdown, reboot, suspend, resume, device enumeration, or unexpected errors. Write "Not tested" where applicable.]

## 6. Event Timeline

Use monotonic kernel timestamps when available. Keep the time unit consistent and identify the source of each event.

| Event | Time since boot (seconds) | Source |
|---|---:|---|
| [Event] | [0.000000] | [Log file] |
| [Event] | [0.000000] | [Log file] |
| [Event] | [0.000000] | [Log file] |

[Write "No timeline available" if monotonic timestamps were not captured.]

## 7. Diagnostic Evidence

List the files collected for this experiment. Use paths relative to this experiment directory.

| File | Evidence contained | Notes |
|---|---|---|
| `diagnostics/diagnostics-summary.txt` | [Summary] | [Notes] |
| `diagnostics/iommu/dmar-log.txt` | [DMAR and IOMMU kernel messages] | [Notes] |
| `diagnostics/iommu/dmar-tpm-timeline.txt` | [Monotonic DMAR and TPM timeline] | [Notes] |
| `diagnostics/tpm/tpm-kernel-log.txt` | [TPM kernel messages] | [Notes] |
| `diagnostics/hardware/boot-parameters.txt` | [Captured kernel command line] | [Notes] |

[Add or remove rows to match the files actually collected. Do not list files that are absent.]

## 8. Comparison with Related Experiments

[Compare only with experiments that have been completed and whose evidence is available. Identify the exact variable that differs. If no comparison is being made, write "Not compared in this report.".]

| Experiment | Difference from this experiment | Relevant result |
|---|---|---|
| [EXP-XXX] | [Single changed variable, if known] | [Observed result] |

## 9. Interpretation

### 9.1. Direct observations

- [Observation supported directly by captured evidence.]
- [Observation supported directly by captured evidence.]

### 9.2. Interpretation and hypotheses

- [Interpretation, clearly identified as an interpretation.]
- [Hypothesis requiring further testing, clearly identified as unconfirmed.]

### 9.3. Causality assessment

[State whether this experiment establishes causality, shows correlation, weakens a hypothesis, or is inconclusive. Do not claim causation unless the experiment supports it.]

## 10. Limitations

- [Missing data, incomplete logs, uncontrolled variables, or other limitations.]
- [Write "No additional limitations identified" only if this has been assessed.]

## 11. Conclusion

[Summarize the result in a few sentences. State whether the objective was achieved, what was observed, and what remains unknown. Do not introduce new evidence here.]

## 12. Reproducibility

| Item | Value |
|---|---|
| Diagnostic script | [Script name and version or Git commit] |
| Collection date and time | [Timestamp and timezone] |
| Experiment directory | [Relative path] |
| Git commit | [Commit hash / Not committed] |
| Deviations from procedure | [None / Describe] |

---

**Disclaimer:** This is an independent hardware and software investigation. The results describe the tested system and configuration only. They do not establish that the same behavior occurs on all ThinkPad P50 systems or other hardware platforms.
