# Experiments

This directory contains the experimental records produced during the investigation of Intel IOMMU and TPM 2.0 initialization on the Lenovo ThinkPad P50.

Each experiment documents its configuration, observations, results, and limitations.

## Experiment Index

| Experiment | Description | Result |
|---|---|---|
| EXP-001 | Kernel 6.14.0-37 with IOMMU enabled | TPM initialization failed |
| EXP-002 | Kernel 6.14.0-37 with IOMMU disabled | TPM initialized |
| EXP-003 | Kernel 7.0.0-44 with IOMMU enabled | TPM initialization failed |
| EXP-004 | Kernel 7.0.0-44 with IOMMU disabled | TPM initialized |
| EXP-005 | Kernel 7.0.0-44 with `iommu.passthrough=1` | TPM initialization failed |
| EXP-006 | Kernel 7.0.0-44 with `intel_iommu=on iommu.passthrough=0 pci=earlydump` | IOMMU active; TPM initialization failed |
| EXP-007a | Custom kernel with Intel MEI DMA alias quirk | DMAR fault reason changed; TPM initialization still failed |

## Experiment Structure

Each experiment should have its own directory containing:

- `results.md`: experimental configuration, observations, interpretation, and outcome.
- Diagnostic output, when available and appropriate for publication.

## Templates

The experiment results template is available at:

`experiments/experiment-results-template.md`

## Notes

Experimental results describe observed behavior under specific configurations. Interpretations and hypotheses are identified separately from directly observed evidence.

A failed experiment is still useful when it narrows down the possible causes or reveals a change in system behavior.