function A=auditCore_v13(DS)
A=struct(); n=numel(DS.trajectories);
allFinite=true; rulValid=true; rulMono=true; dMono=true; failureEndpoint=true;
physicalBounds=true; coupling=true; faultObservability=true; torqueBalance=true; calibration=true;

fprintf('\n============================================================\n');
fprintf('ESP DIGITAL TWIN v13 — FINAL ENGINEERING AUDIT\n');
fprintf('============================================================\n');

for k=1:n
    T=DS.trajectories{k};
    allFinite=allFinite && all(isfinite(T{:,1:21}),'all');
    if any(isfinite(T.RUL_h))
        rr=T.RUL_h(isfinite(T.RUL_h));
        rulValid=rulValid && all(rr>=0) && abs(rr(1)-T.failure_time_h(1))<1e-8 && abs(rr(end))<1e-8;
        rulMono=rulMono && all(diff(rr)<=1e-9);
    end
    dMono=dMono && all(diff(T.degradation_D)>=-1e-10);
    failureEndpoint=failureEndpoint && T.failure_flag(end)==(~strcmpi(T.fault(1),'healthy'));
    physicalBounds=physicalBounds && all(T.flow_m3_s>=0) && all(T.pump_head_m>=0) ...
        && all(T.slip>=0) && all(T.slip<=DS.P.failure.maxSlip+1e-9) ...
        && all(T.hydraulic_efficiency>0) && all(T.motor_speed_rad_s>0);
    coupling=coupling && max(abs(T.motor_speed_rad_s-T.pump_speed_rad_s)) < 0.05*DS.P.control.omegaRef ...
        && all(T.electromagnetic_torque_Nm>=0) && all(T.hydraulic_load_torque_Nm>=0);
    torqueBalance=torqueBalance && ismember('torque_balance_residual_Nm',T.Properties.VariableNames) && ...
        max(abs(T.torque_balance_residual_Nm)) < 5e-4;
    calibration=calibration && all(T.flow_m3_s >= min(DS.P.pump.Qm)-1e-9) ...
        && all(T.flow_m3_s <= max(DS.P.pump.Qm)+1e-9);
    if ~strcmpi(T.fault(1),'healthy')
        n0=max(2,round(0.10*height(T)));
        phys=[T.flow_m3_s,T.pump_head_m,T.stator_current_Aeq,T.electromagnetic_torque_Nm,...
            T.slip,T.speedRMS,T.shaftRMS,T.relativeSpeedRMS];
        delta=max(abs(mean(phys(n0+1:end,:),1)-mean(phys(1:n0,:),1)));
        faultObservability=faultObservability && isfinite(delta) && delta>0;
    end
end

A.allFinite=allFinite; A.rulValid=rulValid; A.rulMonotonic=rulMono;
A.degradationMonotonic=dMono; A.failureEndpoints=failureEndpoint;
A.physicalBounds=physicalBounds; A.motorPumpCoupling=coupling;
A.faultObservability=faultObservability; A.torqueBalance=torqueBalance;
A.calibrationRange=calibration;
A.partitionDisjoint=isempty(intersect(DS.trainIDs,DS.valIDs)) && ...
    isempty(intersect(DS.trainIDs,DS.testIDs)) && isempty(intersect(DS.valIDs,DS.testIDs));
A.partitionComplete=isequal(sort([DS.trainIDs(:);DS.valIDs(:);DS.testIDs(:)]),(1:n)');
A.validationPresent=~isempty(DS.valIDs) && ~isempty(DS.rulValIDs);
A.expectedCounts = (n==140 && numel(DS.trainIDs)==98 && numel(DS.valIDs)==21 && numel(DS.testIDs)==21) || ...
    (n==21 && numel(DS.trainIDs)==7 && numel(DS.valIDs)==7 && numel(DS.testIDs)==7);

fprintf('Trajectories: %d | train=%d val=%d test=%d | RUL=%d\n',n,numel(DS.trainIDs),numel(DS.valIDs),numel(DS.testIDs),numel(DS.rulIDs));
fprintf('Finite=%d | RUL valid=%d | RUL monotonic=%d | D monotonic=%d\n',allFinite,rulValid,rulMono,dMono);
fprintf('Failure endpoints=%d | physical bounds=%d | motor-pump coupling=%d\n',failureEndpoint,physicalBounds,coupling);
fprintf('Torque balance=%d | calibration range=%d | fault observability=%d\n',torqueBalance,calibration,faultObservability);
fprintf('Partition disjoint=%d | complete=%d | validation present=%d\n',A.partitionDisjoint,A.partitionComplete,A.validationPresent);
A.PASS=all([allFinite,rulValid,rulMono,dMono,failureEndpoint,physicalBounds,coupling,...
    faultObservability,torqueBalance,calibration,A.partitionDisjoint,A.partitionComplete,...
    A.validationPresent]);
if A.PASS, fprintf('STATUS: PASS — dataset accepted for Objectives 1–5.\n');
else, fprintf('STATUS: FAIL — dataset must not enter ML pipeline.\n'); end
end
