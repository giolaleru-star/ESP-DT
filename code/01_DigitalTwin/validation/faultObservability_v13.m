function R=faultObservability_v13(DS)
if nargin<1
    S=load('results/ESP_RUL_Full_Dataset_v13.mat'); DS=S.DS;
end
n=numel(DS.trajectories);
R=table(strings(n,1),zeros(n,1),zeros(n,1),zeros(n,1),zeros(n,1),zeros(n,1),...
    zeros(n,1),zeros(n,1),zeros(n,1),zeros(n,1),zeros(n,1),zeros(n,1),...
    zeros(n,1),zeros(n,1),zeros(n,1),zeros(n,1),zeros(n,1),...
    'VariableNames',{'fault','trajectory_id','D_start','D_end','speed_start','speed_end',...
    'flow_start','flow_end','head_start','head_end','current_start','current_end',...
    'torque_start','torque_end','slip_start','slip_end','phys_delta'});

for k=1:n
    T=DS.trajectories{k};
    n0=max(2,round(0.10*height(T)));
    early=mean(T{1:n0,[6 7 12 9 16 19:21]},1);
    late=mean(T{n0+1:end,[6 7 12 9 16 19:21]},1);
    R.fault(k)=string(T.fault(1));
    R.trajectory_id(k)=T.trajectory_id(1);
    R.D_start(k)=T.degradation_D(1); R.D_end(k)=T.degradation_D(end);
    R.speed_start(k)=T.motor_speed_rad_s(1); R.speed_end(k)=T.motor_speed_rad_s(end);
    R.flow_start(k)=T.flow_m3_s(1); R.flow_end(k)=T.flow_m3_s(end);
    R.head_start(k)=T.pump_head_m(1); R.head_end(k)=T.pump_head_m(end);
    R.current_start(k)=T.stator_current_Aeq(1); R.current_end(k)=T.stator_current_Aeq(end);
    R.torque_start(k)=T.electromagnetic_torque_Nm(1); R.torque_end(k)=T.electromagnetic_torque_Nm(end);
    R.slip_start(k)=T.slip(1); R.slip_end(k)=T.slip(end);
    R.phys_delta(k)=max(abs(late-early));
end
R=sortrows(R,{'fault','trajectory_id'});
disp(R);
end
