# ESP DIGITAL TWIN v13 — FINAL DATASET GENERATOR

This package is the finalized synthetic life-scale ESP digital-twin generator for the PhD predictive-maintenance pipeline.

## Scope
The model is an engineering-calibrated, quasi-steady coupled motor–shaft–pump–hydraulic life model. The supplied ESP pump head data and fitted head relation provide the hydraulic calibration anchor. Electrical quantities are generated from an explicit induction-motor torque–slip relation coupled to the hydraulic mechanical load; they are model quantities, not manufacturer measurements.

The model is therefore suitable for controlled algorithm-development and methodological validation. It must not be described as field-validated ESP lifetime data.

## Time representation
- Life-scale sampling: 0.1 h (6 min).
- RUL unit: hours.
- Fast shaft observables are represented as equivalent short-window RMS quantities using the configured fast-window parameters.
- The 45–90 h failure horizon is an accelerated synthetic life scale, not a claim about actual field ESP lifetime.

## Fault scenarios
1. healthy
2. pump_wear
3. scaling
4. bearing_wear
5. motor_electrical
6. shaft_degradation
7. combined

## Final dataset
- 20 trajectories per scenario.
- 140 trajectories total.
- 98 train, 21 validation, 21 test.
- Splitting is trajectory-level and performed independently within each scenario so every fault class is represented in all three partitions.
- RUL trajectories exclude healthy records.

## Physical consistency controls
1. Pump operating point is restricted to the supplied pump-flow calibration range; unsupported flow extrapolation is not used.
2. Motor slip is solved from the low-slip branch of the torque–slip relation for the pump mechanical load.
3. Controller frequency is selected from the requested speed and solved slip, subject to configured frequency limits.
4. Motor electromagnetic torque is explicitly matched to the mechanical pump load at the quasi-steady point.
5. Motor–pump speed agreement, torque balance, physical bounds, calibration range, degradation monotonicity, RUL monotonicity, failure endpoint and partition integrity are audited.
6. Fault observability is reported using physical channels rather than labels alone.

## Required final workflow
First run the pilot and audit. Only after the pilot reports PASS should the full 140-trajectory dataset be generated and audited.

```matlab
clear; clc;
root = fileparts(fileparts(which('espTwinConfig_v13')));
restoredefaultpath; rehash toolboxcache;
addpath(genpath(root)); cd(root);

P = espTwinConfig_v13();
DS = generatePilotDataset_v13();
A = auditPilotDataset_v13(DS);
R = faultObservability_v13(DS);
plotPilotDataset_v13(DS);
```

For the final dataset:

```matlab
DS = generateFullDataset_v13();
A = auditFullDataset_v13(DS);
R = faultObservability_v13(DS);
```

Do not proceed to KAE/ensemble/RTE/PFO experiments unless the final audit reports PASS.


FINAL v13 FIXES INCLUDED
- Explicit torque-balance residual and motor-overload fields are stored in every trajectory table.
- Pilot partition is 7/7/7 (train/validation/test); full partition is 98/21/21.
- Engineering audit checks the required fields and expected partition counts.
- Fault-observability table is preallocated without MATLAB row-extension warnings.
