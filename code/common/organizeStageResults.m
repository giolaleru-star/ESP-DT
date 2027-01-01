function organizeStageResults(workDir,matDir,outDir)
% ORGANIZESTAGERESULTS  Moves every .mat file found (recursively) in workDir to
% matDir, and every .png/.csv/.txt file to outDir. Other files (.fig, .pdf)
% are moved to outDir as well, except .mat. The working folder is then removed.
if ~exist(workDir,'dir'), return; end
L = dir(fullfile(workDir,'**','*.*')); L = L(~[L.isdir]);
for k = 1:numel(L)
    src = fullfile(L(k).folder,L(k).name);
    [~,~,ext] = fileparts(L(k).name);
    if strcmpi(ext,'.mat'), dst = matDir; else, dst = outDir; end
    if ~exist(dst,'dir'), mkdir(dst); end
    movefile(src,fullfile(dst,L(k).name),'f');
end
try, rmdir(workDir,'s'); catch, end
end
