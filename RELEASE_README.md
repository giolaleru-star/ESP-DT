# ESP-DT: Electrical Submersible Pump Digital Twin and Run-to-Failure Dataset

A physics-based MATLAB digital twin of an electrical submersible pump (ESP) and
140 audited run-to-failure trajectories (99,566 samples, 20 sensor channels)
covering healthy operation and six fault scenarios, for research on fault
diagnosis, remaining useful life (RUL) estimation and predictive maintenance.

> Developed in the PhD thesis *A Novel Predictive Maintenance Framework for
> Electrical Submersible Pumps in the Oil and Gas Industry*, G. I. Olaleru,
> Obafemi Awolowo University, Ile-Ife, 2026.

## Contents
| Folder | What it holds |
| --- | --- |
| `code/01_DigitalTwin` | Twin model, data generator and audit |
| `code/common` | Settings shared by the scripts |
| `data/trajectories` | One CSV per trajectory (`traj_001.csv` ... `traj_140.csv`) |
| `data/split.csv` | Scenario, sample count and train/validation/test partition of every trajectory |
| `data/data_dictionary.csv` | Name, unit and meaning of each of the 36 columns |
| `audit/` | Output of the 14 engineering checks and the fault-observability table |
| `meta/` | Environment, required toolboxes, run time and SHA-256 checksums |

## Scenarios
Healthy, pump wear, scaling, bearing wear, motor electrical, shaft degradation
and combined; 20 trajectories each, split 14/3/3 by trajectory.

## Requirements
MATLAB R2024b. Toolboxes: see `meta/environment.txt`. The CSV data need no MATLAB.

## Quick start
```matlab
% regenerate and audit the dataset (seed 42, fully reproducible)
RUN_ALL_ESP_PdM            % or the generator entry point in 01_DigitalTwin
```
```python
import pandas as pd
split = pd.read_csv("data/split.csv")
traj  = pd.read_csv("data/trajectories/traj_001.csv")
```

## Scope and limits
The twin is calibrated at test-facility scale (up to 3.47 L/s, 7.5 m head) with an
accelerated 45-90 h life, a fixed operating point and milder noise than field data.
It is not a replica of a field well.

## Sources of the model
Equations and parameters are taken from Peroutka (2022), *ESP Testing Facility
Digital Twin*, MSc thesis, Montanuniversitaet Leoben, and Kullick & Hackl (2017),
*Energies* 10(10), 1659, https://doi.org/10.3390/en10101659.

## Licence
Code: MIT (`LICENSE`). Data: CC BY 4.0 (`LICENSE-DATA`).

## Citation
See `CITATION.cff`. Funding: Petroleum Technology Development Fund (PTDF), Nigeria.
