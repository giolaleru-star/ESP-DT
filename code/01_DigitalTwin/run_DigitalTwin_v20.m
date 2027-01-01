function DS = run_DigitalTwin_v20(regenerate)
% RUN_DIGITALTWIN_V20  Generate, audit and document the ESP digital-twin dataset.
%   run_DigitalTwin_v20(true)  : generate pilot -> audit -> full -> audit
%   run_DigitalTwin_v20(false) : load the existing full dataset and only
%                                produce the audit, figures and tables
if nargin<1, regenerate=true; end
FW = frameworkConfig_v20(); P = espTwinConfig_v13();
fprintf('\n=== ESP DIGITAL TWIN (frequency law: %s) ===\n', ...
    ternary(P.control.useV13FrequencyLaw,'v13 (thesis dataset)','corrected'));
if regenerate
    fprintf('STEP 1: pilot dataset (3 trajectories/scenario)\n');
    DSp = generatePilotDataset_v13();
    Ap  = auditPilotDataset_v13(DSp);
    assert(auditPassed(Ap),'Pilot audit FAILED - full dataset not generated.');
    fprintf('STEP 2: full dataset (20 trajectories/scenario)\n');
    DS = generateFullDataset_v13();
else
    S = load(FW.datasetFile); DS = S.DS;
end
fprintf('STEP 3: full engineering audit\n');
A = auditFullDataset_v13(DS);
TA = auditTable(A);
dev = cellfun(@(T) mean(abs(T.motor_speed_rad_s-T.speed_reference_rad_s)./T.speed_reference_rad_s),DS.trajectories);
TA = [TA; table("meanSpeedDeviation_percent",string(sprintf('%.2f',100*mean(dev))),'VariableNames',{'Check','Result'})];
saveTable_v20(TA,'DT_Table_Audit','DigitalTwin_Tables'); disp(TA);
fprintf('STEP 4: fault observability\n');
R = faultObservability_v13(DS);
saveTable_v20(R,'DT_Table_FaultObservability','DigitalTwin_Tables');
fprintf('STEP 5: figures and tables\n');
makeDigitalTwinFigures_v20(DS,P);
makeDigitalTwinTables_v20(DS,P);
fprintf('Digital twin stage complete. Figures: %s\n',FW.figDir);
end
function ok = auditPassed(A)
ok = isfield(A,'PASS') && A.PASS;
end
function T = auditTable(A)
f = fieldnames(A); name = strings(0,1); val = strings(0,1);
for i=1:numel(f)
    v = A.(f{i});
    if (islogical(v)||isnumeric(v)) && isscalar(v)
        name(end+1,1)=string(f{i}); %#ok<AGROW>
        if islogical(v), val(end+1,1)=ternary(v,"PASS","FAIL"); else, val(end+1,1)=string(v); end %#ok<AGROW>
    end
end
T = table(name,val,'VariableNames',{'Check','Result'});
end
function out = ternary(c,a,b)
if c, out=a; else, out=b; end
end
