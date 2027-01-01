function run_DigitalTwin_Stage(S)
% RUN_DIGITALTWIN_STAGE  Generates, audits and documents the ESP digital-twin dataset.
% Outputs: MAT_Results/DigitalTwin/ESP_RUL_{Pilot,Full}_Dataset_v13.mat
%          Figures_Tables/DigitalTwin/*.png, *.csv, *.txt
out = S.out.DigitalTwin; P = espTwinConfig_v13();
fprintf('Frequency-command correction: %d (0 = thesis dataset)\n',P.control.fixFrequencyCommand);
if S.runPilot
    DSp = generatePilotDataset_v13(); Ap = auditPilotDataset_v13(DSp);
    writeAudit(Ap,fullfile(S.work.DigitalTwin,'DT_Audit_Pilot.csv'));
    if S.stopOnAuditFail && ~Ap.PASS, error('Pilot audit FAILED - full dataset not generated.'); end
end
DS = generateFullDataset_v13(); A = auditFullDataset_v13(DS);
writeAudit(A,fullfile(S.work.DigitalTwin,'DT_Audit_Full.csv'));
if S.stopOnAuditFail && ~A.PASS, error('Full-dataset audit FAILED.'); end
FO = faultObservability_v13(DS); writetable(FO,fullfile(S.work.DigitalTwin,'DT_Fault_Observability.csv'));
organizeStageResults(S.work.DigitalTwin,S.mat.DigitalTwin,out);
DT_Thesis_Figures(DS,P,out);
end
function writeAudit(A,file)
f = fieldnames(A); keep = cellfun(@(n) islogical(A.(n)) && isscalar(A.(n)),f);
f = f(keep); v = cellfun(@(n) A.(n),f);
writetable(table(string(f),v,'VariableNames',{'Check','Passed'}),file);
end
