function DS = generatePilotDataset_v13(varargin)
P=espTwinConfig_v13();
nps=P.life.nTrajPerScenarioPilot;
for k=1:2:numel(varargin)
    switch lower(varargin{k})
        case 'ntrajperscenario'
            nps=varargin{k+1};
        otherwise
            error('Unknown option: %s',varargin{k});
    end
end
DS=generateCore_v13(P,nps,'pilot');
file=fullfile(P.outputRoot,'ESP_RUL_Pilot_Dataset_v13.mat');
save(file,'DS','-v7.3');
writeMeta_v13(DS,P,'pilot');
fprintf('Saved: %s\n',file);
end

function writeMeta_v13(DS,P,mode)
writetable(struct2table(DS.meta),fullfile(P.outputRoot,...
    sprintf('trajectory_metadata_v13_%s.csv',mode)));
writetable(table(DS.trainIDs,'VariableNames',{'trajectory_id'}),...
    fullfile(P.outputRoot,sprintf('train_trajectory_ids_v13_%s.csv',mode)));
writetable(table(DS.valIDs,'VariableNames',{'trajectory_id'}),...
    fullfile(P.outputRoot,sprintf('validation_trajectory_ids_v13_%s.csv',mode)));
writetable(table(DS.testIDs,'VariableNames',{'trajectory_id'}),...
    fullfile(P.outputRoot,sprintf('test_trajectory_ids_v13_%s.csv',mode)));
end
