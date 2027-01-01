function run_ALL_v20(varargin)
% RUN_ALL_V20  Complete ESP predictive-maintenance framework, end to end:
%   Digital twin -> Objective 1 (KAE) -> Objective 2 (classification)
%   -> Objective 3 (deterministic RUL) -> Objective 4 (probabilistic RUL)
%   -> Objective 5 (integrated maintenance framework) -> ablation studies.
%
% Usage:
%   run_ALL_v20                        % run every stage
%   run_ALL_v20('stages',[0 1 2])      % run selected stages only
%   run_ALL_v20('regenerate',false)    % reuse the existing digital-twin dataset
% Stages: 0 digital twin, 1-5 objectives, 6 ablation (raw-feature benchmarks).
% All figures are written to FIGURES/ (PNG + PDF), all tables to TABLES/
% (CSV + one Excel workbook per stage). Requires MATLAB R2024b with the
% Statistics and Machine Learning and Deep Learning toolboxes (Python
% 'xgboost' optional; otherwise a MATLAB boosted-tree fallback is used).
p = inputParser; addParameter(p,'stages',0:6); addParameter(p,'regenerate',true); parse(p,varargin{:});
st = p.Results.stages;
root = fileparts(mfilename('fullpath'));
addpath(fullfile(root,'00_Common'));
FW = frameworkConfig_v20();
for d = {FW.dtDir,FW.o1Dir,FW.o2Dir,FW.o3Dir,FW.o4Dir,FW.o5Dir}, addpath(genpath(d{1})); end
rng(FW.seed,'twister'); t0 = tic;
fprintf('ESP framework v20 | V13 frequency law: %d | label mode: %s\n',FW.useV13FrequencyLaw,FW.labelMode);
if any(st==0), run_DigitalTwin_v20(p.Results.regenerate); end
if any(st==1), run_Objective1_KAE_v13(); end
if any(st==2), run_Objective2_Ensemble_v13(); end
if any(st==3), run_Objective3_RUL_v20(); end
if any(st==4), run_Objective4_PFO_v20(); end
if any(st==5), run_Objective5_Integrated_v20(); end
if any(st==6)
    fprintf('\n=== ABLATION: raw-window features instead of the KAE ===\n');
    runObjective2RawAblation_v20();
    runObjective3RawAblation_v20();
end
fprintf('\nFramework complete in %.1f min.\nFigures: %s\nTables : %s\n',toc(t0)/60,FW.figDir,FW.tabDir);
end
