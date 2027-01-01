%% export_dataset_package.m
% Packages the ESP digital-twin code, dataset, split, audit results, figures
% and environment details for the dataset article and the GitHub release.
%
% HOW TO USE
%   1. Copy this file into the root of ESP_PdM_Thesis_MATLAB (the folder that
%      holds RUN_ALL_ESP_PdM.m, 01_DigitalTwin and common).
%   2. Check the four settings in the CONFIG block below.
%   3. Run it in MATLAB R2024b:   >> export_dataset_package
%   4. Send back the zip it names at the end (release_<date_time>.zip).
%
% Nothing in the original package is changed: everything is written to the
% a new folder release_<date_time> next to this file, so earlier runs are kept.

clear; clc;

%% ---------------- CONFIG (check these four lines) ----------------
pkgRoot      = fileparts(mfilename('fullpath'));   % package root
datasetFile  = '';      % leave '' to search results/MAT_Results automatically,
                        % or give the full path of the .mat file with the 140 trajectories
doRegenerate = false;   % true = regenerate the 140 trajectories and time the run
generatorFcn = '';      % name of the script/function that generates the dataset
                        % (e.g. 'run_DT_generator'); used only when doRegenerate = true
%% -----------------------------------------------------------------

fclose('all');                                    % release files left open by an earlier failed run
if contains(pkgRoot, {'Rar$', [filesep 'Temp' filesep]}, 'IgnoreCase', true)
    error(['This script is running from a temporary folder (%s).\n' ...
           'Extract the zip first, then copy export_dataset_package.m into your ' ...
           'ESP_PdM_Thesis_MATLAB folder and run it from there.'], pkgRoot);
end
if ~exist(fullfile(pkgRoot,'01_DigitalTwin'),'dir')
    error(['01_DigitalTwin was not found in %s.\n' ...
           'Copy export_dataset_package.m into the ESP_PdM_Thesis_MATLAB folder ' ...
           '(the one that holds 01_DigitalTwin, common and RUN_ALL_ESP_PdM.m) and run it there.'], pkgRoot);
end
rel   = fullfile(pkgRoot, ['release_' char(datetime('now','Format','yyyyMMdd_HHmmss'))]);
dirs  = {'code','data','data/trajectories','audit','figures','meta'};
for d = dirs, mkdir(fullfile(rel, d{1})); end
logf  = fopen(fullfile(rel,'meta','export_log.txt'),'w');
say   = @(varargin) fprintf_both(logf, varargin{:});
say('Export started %s\n', char(datetime('now')));

%% 1. CODE -----------------------------------------------------------------
codeItems = {'01_DigitalTwin','common'};
for c = codeItems
    src = fullfile(pkgRoot, c{1});
    if exist(src,'dir')
        copyfile(src, fullfile(rel,'code',c{1}));
        say('[code] copied %s\n', c{1});
    else
        say('[code] WARNING: folder %s not found\n', c{1});
    end
end
runs = dir(fullfile(pkgRoot,'RUN_*.m'));
for k = 1:numel(runs)
    copyfile(fullfile(runs(k).folder, runs(k).name), fullfile(rel,'code'));
    say('[code] copied %s\n', runs(k).name);
end
% strip bulky result files that may sit inside the code folders
junk = [dir(fullfile(rel,'code','**','*.mat')); dir(fullfile(rel,'code','**','*.asv'))];
for k = 1:numel(junk), delete(fullfile(junk(k).folder, junk(k).name)); end

%% 2. DATASET --------------------------------------------------------------
if isempty(datasetFile)
    cand = dir(fullfile(pkgRoot,'results','MAT_Results','**','*.mat'));
    cand = cand(contains(lower({cand.folder}), {'01','twin','dt'}) | ...
                contains(lower({cand.name}),   {'dataset','traj','dt_'}));
    if isempty(cand)
        error('No dataset .mat found. Set datasetFile in the CONFIG block.');
    end
    [~, i] = max([cand.bytes]);                  % the largest is usually the dataset
    datasetFile = fullfile(cand(i).folder, cand(i).name);
end
say('[data] dataset file: %s\n', datasetFile);
S = load(datasetFile);
[T, splitVec, how] = find_trajectories(S);
say('[data] found %d trajectories (%s)\n', numel(T), how);
if numel(T) ~= 140
    say('[data] WARNING: expected 140 trajectories, found %d\n', numel(T));
end

nSamp = 0; info = cell(numel(T), 5);
for k = 1:numel(T)
    tk   = T{k};
    scen = first_value(tk, {'Scenario','scenario','FaultLabel','fault','Fault','Class','label'});
    tid  = first_value(tk, {'TrajectoryID','trajID','traj_id','Trajectory','ID'});
    if isempty(tid) || (isnumeric(tid) && isnan(tid)), tid = k; end
    part = '';
    if ~isempty(splitVec), part = char(string(splitVec(k))); end
    if isempty(part), part = char(string(first_value(tk, {'Partition','partition','Split','split','Set'}))); end
    fname = sprintf('traj_%03d.csv', k);
    writetable(tk, fullfile(rel,'data','trajectories',fname));
    nSamp = nSamp + height(tk);
    info(k,:) = {k, string(tid), string(scen), height(tk), string(part)};
end
split = cell2table(info, 'VariableNames', ...
        {'file_index','trajectory_id','scenario','n_samples','partition'});
split.file = compose('traj_%03d.csv', split.file_index);
writetable(split, fullfile(rel,'data','split.csv'));
say('[data] %d samples written; split.csv written\n', nSamp);
if all(split.partition == "")
    say('[data] WARNING: no train/validation/test labels found in the .mat file.\n');
    say('        Fill the "partition" column of split.csv by hand (14/3/3 per scenario).\n');
end
summ = groupsummary(split, {'scenario','partition'});
writetable(summ, fullfile(rel,'data','split_summary.csv'));

% data dictionary from the first trajectory
t1 = T{1}; nv = width(t1);
units = repmat({''},1,nv); desc = repmat({''},1,nv);
if ~isempty(t1.Properties.VariableUnits),        units = t1.Properties.VariableUnits;        end
if ~isempty(t1.Properties.VariableDescriptions), desc  = t1.Properties.VariableDescriptions; end
types = varfun(@class, t1, 'OutputFormat','cell');
dd = table((1:nv)', t1.Properties.VariableNames', types', units', desc', ...
     'VariableNames', {'column','name','matlab_class','unit','description'});
writetable(dd, fullfile(rel,'data','data_dictionary.csv'));
say('[data] data_dictionary.csv: %d columns (thesis says 36)\n', nv);

%% 3. AUDIT ----------------------------------------------------------------
aud = [dir(fullfile(pkgRoot,'results','**','*udit*')); ...
       dir(fullfile(pkgRoot,'results','**','*Observability*'))];
aud = aud(~[aud.isdir]);
for k = 1:numel(aud)
    copyfile(fullfile(aud(k).folder, aud(k).name), fullfile(rel,'audit'));
    say('[audit] copied %s\n', aud(k).name);
end
if isempty(aud)
    say('[audit] WARNING: no audit file found under results/. Run the audit\n');
    say('        script in 01_DigitalTwin and re-run this export.\n');
end

%% 4. FIGURES --------------------------------------------------------------
figRoot = fullfile(pkgRoot,'results','Figures_Tables');
fd = dir(figRoot); fd = fd([fd.isdir] & ~startsWith({fd.name},'.'));
fd = fd(contains(lower({fd.name}), {'01','twin','dt'}));
for k = 1:numel(fd)
    copyfile(fullfile(figRoot, fd(k).name), fullfile(rel,'figures',fd(k).name));
    say('[figures] copied %s\n', fd(k).name);
end
if isempty(fd), say('[figures] WARNING: no digital-twin figure folder found\n'); end

%% 5. ENVIRONMENT, TOOLBOXES AND RUN TIME ---------------------------------
ef = fopen(fullfile(rel,'meta','environment.txt'),'w');
fprintf(ef,'MATLAB %s\nComputer: %s\nCores: %d\n', version, computer, feature('numcores'));
try, [~,m] = memory; fprintf(ef,'RAM: %.1f GB\n', m.PhysicalMemory.Total/2^30); catch, end
v = ver; fprintf(ef,'\nInstalled products:\n');
for k = 1:numel(v), fprintf(ef,'  %s %s\n', v(k).Name, v(k).Version); end

genFiles = dir(fullfile(pkgRoot,'01_DigitalTwin','**','*.m'));
genFiles = fullfile({genFiles.folder}, {genFiles.name});
try
    [~, prods] = matlab.codetools.requiredFilesAndProducts(genFiles);
    fprintf(ef,'\nProducts needed by 01_DigitalTwin alone:\n');
    for k = 1:numel(prods), fprintf(ef,'  %s %s\n', prods(k).Name, prods(k).Version); end
    say('[env] generator needs: %s\n', strjoin({prods.Name}, ', '));
catch ME
    say('[env] could not list required products: %s\n', ME.message);
end

if doRegenerate && ~isempty(generatorFcn)
    say('[env] regenerating the dataset with %s ...\n', generatorFcn);
    t0 = tic; feval(generatorFcn); dt = toc(t0);
    fprintf(ef,'\nDataset regeneration time: %.1f s (%.1f min)\n', dt, dt/60);
    say('[env] regeneration took %.1f min\n', dt/60);
else
    fprintf(ef,'\nDataset regeneration time: not measured (set doRegenerate = true)\n');
end
fclose(ef);

%% 6. CHECKSUMS AND ZIP ----------------------------------------------------
files = dir(fullfile(rel,'data','**','*.csv'));
cf = fopen(fullfile(rel,'meta','SHA256SUMS.txt'),'w');
for k = 1:numel(files)
    p = fullfile(files(k).folder, files(k).name);
    fprintf(cf,'%s  %s\n', sha256(p), erase(p, [rel filesep]));
end
fclose(cf);
say('Export finished %s\n', char(datetime('now')));
fclose(logf);
zipName = [rel '.zip'];
zip(zipName, rel);
fprintf('\nDone. Send back: %s\n', zipName);

%% ========================= helper functions ==============================
function fprintf_both(fid, varargin)
    fprintf(varargin{:}); fprintf(fid, varargin{:});
end

function v = first_value(t, names)
    v = '';
    for n = names
        if ismember(n{1}, t.Properties.VariableNames)
            x = t.(n{1}); v = x(1); if iscell(v), v = v{1}; end; return
        end
    end
end

function [T, splitVec, how] = find_trajectories(S)
% Finds the trajectories in any of the usual layouts, also when they sit
% inside a wrapper struct (e.g. DS.data, DS.trajectories, DS.split ...):
% a cell array of tables, a struct array of tables, or one long table with a
% trajectory-ID column.
    [T, how, path] = search(S, 'S', 0);
    if isempty(T)
        fprintf('\nStructure of the .mat file (send this if the export fails):\n');
        show(S, 'S', 0);
        error('Could not find the trajectories. See the structure printed above.');
    end
    splitVec = find_split(S, T);
    how = sprintf('%s at %s', how, path);
end

function [T, how, path] = search(x, name, depth)
    T = {}; how = ''; path = '';
    if depth > 4, return, end
    if iscell(x) && numel(x) > 1 && all(cellfun(@istable, x(:)))
        T = x(:)'; how = 'cell array of tables'; path = name; return
    end
    if istable(x) && height(x) > 1000
        v = x.Properties.VariableNames;
        id = v(contains(lower(v), {'traj','run_id','runid'}) | strcmpi(v,'ID') | strcmpi(v,'run'));
        if ~isempty(id)
            g = findgroups(x.(id{1}));
            T = splitapply(@(r) {x(r,:)}, (1:height(x))', g)';
            how = sprintf('long table split by "%s"', id{1}); path = name; return
        end
    end
    if isstruct(x) && numel(x) > 1
        f = fieldnames(x);
        for j = 1:numel(f)
            if istable(x(1).(f{j}))
                T = arrayfun(@(s) s.(f{j}), x(:)', 'UniformOutput', false);
                how = 'struct array of tables'; path = [name '.' f{j}]; return
            end
        end
    end
    if isstruct(x) && isscalar(x)
        f = fieldnames(x);
        for j = 1:numel(f)
            [T, how, path] = search(x.(f{j}), [name '.' f{j}], depth + 1);
            if ~isempty(T), return, end
        end
    end
end

function sp = find_split(S, T)
% Returns "train"/"validation"/"test" per trajectory when the file holds it:
% (a) a partition column inside each trajectory table,
% (b) a 140-element label vector anywhere in the file, or
% (c) index or ID lists in fields whose names contain train / val / test.
    n = numel(T); sp = strings(n,1);
    for k = 1:n
        v = T{k}.Properties.VariableNames;
        c = v(contains(lower(v), {'partition','split','subset'}));
        if ~isempty(c), x = T{k}.(c{1}); sp(k) = string(x(1)); end
    end
    if all(sp ~= ""), return, end
    flat = flatten(S, 'S', {});
    for i = 1:size(flat,1)
        x = flat{i,2};
        if (isstring(x) || iscellstr(x) || iscategorical(x)) && numel(x) == n
            sp = string(x(:)); return
        end
    end
    ids = strings(n,1);
    for k = 1:n
        v = T{k}.Properties.VariableNames;
        c = v(contains(lower(v), {'traj','run_id','runid'}) | strcmpi(v,'ID'));
        if ~isempty(c), x = T{k}.(c{1}); ids(k) = string(x(1)); else, ids(k) = string(k); end
    end
    keys = {'train','train'; 'val','validation'; 'test','test'};
    for i = 1:size(flat,1)
        nm = lower(flat{i,1}); x = flat{i,2};
        leaf = regexp(nm, '[^.]+$', 'match', 'once');
        for q = 1:3
            if contains(leaf, keys{q,1}) && (isnumeric(x) || islogical(x) || isstring(x) || iscellstr(x))
                if islogical(x) && numel(x) == n
                    sp(x(:)) = keys{q,2};
                elseif isnumeric(x) && all(x(:) >= 1 & x(:) <= n & x(:) == round(x(:)))
                    hit = ismember(string(x(:)), ids);
                    if all(hit), sp(ismember(ids, string(x(:)))) = keys{q,2};
                    else,        sp(x(:)) = keys{q,2}; end
                elseif isstring(x) || iscellstr(x)
                    sp(ismember(ids, string(x(:)))) = keys{q,2};
                end
            end
        end
    end
end

function out = flatten(x, name, out)
    out(end+1,:) = {name, x};
    if isstruct(x) && isscalar(x)
        f = fieldnames(x);
        for j = 1:numel(f), out = flatten(x.(f{j}), [name '.' f{j}], out); end
    end
end

function show(x, name, depth)
    if depth > 3, return, end
    sz = strjoin(string(size(x)), 'x');
    extra = '';
    if istable(x), extra = [' vars: ' strjoin(x.Properties.VariableNames(1:min(12,end)), ', ')]; end
    fprintf('%s%s  [%s %s]%s\n', repmat('  ',1,depth), name, sz, class(x), extra);
    if isstruct(x) && isscalar(x)
        f = fieldnames(x);
        for j = 1:numel(f), show(x.(f{j}), f{j}, depth + 1); end
    elseif iscell(x) && ~isempty(x)
        show(x{1}, [name '{1}'], depth + 1);
    elseif isstruct(x) && ~isempty(x)
        show(x(1), [name '(1)'], depth + 1);
    end
end

function h = sha256(p)
    md = java.security.MessageDigest.getInstance('SHA-256');
    fid = fopen(p,'r'); b = fread(fid, Inf, '*uint8'); fclose(fid);
    md.update(b);
    h = lower(reshape(dec2hex(typecast(md.digest(),'uint8'))',1,[]));
end
