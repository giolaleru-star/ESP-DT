function S = thesisSettings()
% THESISSETTINGS  Folder layout and global options for the full thesis pipeline.
%
% results/
%   MAT_Results/      <- only .mat files
%       DigitalTwin, Objective1, Objective2, Objective3, Objective4, Objective5, Ablation
%   Figures_Tables/   <- only .png figures and .csv/.txt tables and text
%       DigitalTwin, Objective1, ..., Objective5, Ablation, Research_Gap_Summary
%   _work/            <- temporary working folders (emptied after each stage)
S.root   = fileparts(fileparts(mfilename('fullpath')));
S.results = fullfile(S.root,'results');
S.stages = {'DigitalTwin','Objective1','Objective2','Objective3','Objective4','Objective5','Ablation'};
for i = 1:numel(S.stages)
    st = S.stages{i};
    S.mat.(st)  = fullfile(S.results,'MAT_Results',st);
    S.out.(st)  = fullfile(S.results,'Figures_Tables',st);
    S.work.(st) = fullfile(S.results,'_work',st);
end
S.out.Summary = fullfile(S.results,'Figures_Tables','Research_Gap_Summary');
% ---- Options ----
S.fixFrequencyCommand = false;   % false reproduces the thesis dataset (Section 3.2.4)
S.runPilot            = true;    % pilot dataset + audit before the full dataset
S.stopOnAuditFail     = true;
% ---- Environment variables read by the package configuration files ----
setenv('ESP_WORK_DT',S.work.DigitalTwin); setenv('ESP_MAT_DT',S.mat.DigitalTwin);
setenv('ESP_WORK_O1',S.work.Objective1);  setenv('ESP_MAT_O1',S.mat.Objective1);
setenv('ESP_WORK_O2',S.work.Objective2);  setenv('ESP_MAT_O2',S.mat.Objective2);
setenv('ESP_WORK_O3',S.work.Objective3);  setenv('ESP_MAT_O3',S.mat.Objective3);
setenv('ESP_WORK_O4',S.work.Objective4);  setenv('ESP_MAT_O4',S.mat.Objective4);
setenv('ESP_FIX_FREQ',num2str(S.fixFrequencyCommand));
f = fieldnames(S.mat);
for i = 1:numel(f)
    mk(S.mat.(f{i})); mk(S.work.(f{i}));
end
f = fieldnames(S.out);
for i = 1:numel(f), mk(S.out.(f{i})); end
end
function mk(d), if ~exist(d,'dir'), mkdir(d); end, end
