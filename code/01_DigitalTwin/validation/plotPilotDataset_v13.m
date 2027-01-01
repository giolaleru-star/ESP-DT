function plotPilotDataset_v13(DS)
if nargin<1
    S=load('results/ESP_RUL_Pilot_Dataset_v13.mat'); DS=S.DS;
end
faults=unique(string(cellfun(@(T) char(T.fault(1)),DS.trajectories,'UniformOutput',false)),'stable');
for s=1:numel(faults)
    idx=find(strcmpi(string(cellfun(@(T) char(T.fault(1)),DS.trajectories,'UniformOutput',false)),faults(s)),1);
    T=DS.trajectories{idx};
    figure('Name',['v13 - ' char(faults(s))],'Color','w');
    tiledlayout(3,1,'Padding','compact','TileSpacing','compact');
    nexttile; plot(T.time_h,T.degradation_D,'LineWidth',1.3); grid on;
    ylabel('D'); title(char(faults(s)));
    nexttile; plot(T.time_h,T.flow_m3_s,'LineWidth',1.3); grid on;
    ylabel('Flow (m^3/s)');
    nexttile; plot(T.time_h,T.RUL_h,'LineWidth',1.3); grid on;
    ylabel('RUL (h)'); xlabel('Time (h)');
end
end
