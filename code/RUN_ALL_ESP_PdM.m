function RUN_ALL_ESP_PdM(stages)
% RUN_ALL_ESP_PdM  Runs the complete thesis pipeline and organizes all outputs.
%
%   RUN_ALL_ESP_PdM            runs every stage in order
%   RUN_ALL_ESP_PdM({'Objective4','Objective5'})   runs selected stages only
%
% Stage order: DigitalTwin, Objective1 (KAE), Objective2 (ensemble),
% Objective3 (deterministic RUL), Objective4 (PF probabilistic RUL),
% Objective5 (integrated framework), Ablation (raw-feature benchmarks),
% Summary (research-gap evidence figures and table).
%
% Outputs: results/MAT_Results/<stage>/*.mat
%          results/Figures_Tables/<stage>/*.png, *.csv, *.txt
% Requires MATLAB R2024b, Statistics and Machine Learning Toolbox and
% Deep Learning Toolbox. Python XGBoost is optional (MATLAB fallback used otherwise).
allStages = {'DigitalTwin','Objective1','Objective2','Objective3','Objective4','Objective5','Ablation','Summary'};
if nargin < 1, stages = allStages; end
root = fileparts(mfilename('fullpath'));
for i = 1:numel(stages)
    st = stages{i};
    addStagePaths(root);  S = thesisSettings();
    logDir = S.out.Summary; if isfield(S.out,st), logDir = S.out.(st); end
    diary(fullfile(logDir,[st '_console_log.txt'])); diary on;
    fprintf('\n#################### STAGE: %s ####################\n',st);
    t0 = tic;
    switch st
        case 'DigitalTwin'
            addStagePaths(root,'01_DigitalTwin'); run_DigitalTwin_Stage(S);
        case 'Objective1'
            run_Objective1_KAE_v13(); addStagePaths(root,'02_Objective1_KAE'); S = thesisSettings();
            organizeStageResults(S.work.Objective1,S.mat.Objective1,S.out.Objective1);
            O1_Thesis_Extras(S);
        case 'Objective2'
            run_Objective2_Ensemble_v13(); addStagePaths(root,'03_Objective2_Ensemble'); S = thesisSettings();
            organizeStageResults(S.work.Objective2,S.mat.Objective2,S.out.Objective2);
            O2_Thesis_Extras(S);
        case 'Objective3'
            addStagePaths(root,'04_Objective3_RUL'); run_Objective3_RUL_v15(S);
        case 'Objective4'
            addStagePaths(root,'05_Objective4_PFO'); run_Objective4_PFO_v17(S);
        case 'Objective5'
            addStagePaths(root,'06_Objective5_Integrated'); run_Objective5_Integrated(S);
        case 'Ablation'
            addStagePaths(root,{'02_Objective1_KAE','03_Objective2_Ensemble','07_Ablation_RawFeatures'});
            run_Ablation_RawFeatures(S);
        case 'Summary'
            addStagePaths(root,'08_Research_Gap_Summary'); run_Research_Gap_Summary(S);
    end
    if isfield(S.work,st), organizeStageResults(S.work.(st),S.mat.(st),S.out.(st)); end
    fprintf('Stage %s finished in %.1f min.\n',st,toc(t0)/60);
    diary off;
end
fprintf('\nAll requested stages complete. See the results folder.\n');
end
function addStagePaths(root,sub)
% The package run_* functions call restoredefaultpath; re-add paths each stage.
addpath(fullfile(root,'common'));
if nargin > 1
    if ischar(sub), sub = {sub}; end
    for k = 1:numel(sub), addpath(genpath(fullfile(root,sub{k}))); end
end
end
