function makeDigitalTwinTables_v20(DS,P)
% MAKEDIGITALTWINTABLES_V20  Parameter, dataset and partition tables.
wb = 'DigitalTwin_Tables';
% Parameters
p = {'Pump reference speed (rad/s)',P.pump.omegaRef; 'Head coefficient a',P.pump.headCoeff(1);
     'Head coefficient b',P.pump.headCoeff(2); 'Head coefficient c',P.pump.headCoeff(3);
     'Nominal hydraulic efficiency',P.pump.eta0; 'Static head (m)',P.hydraulic.Hstatic;
     'System resistance K_sys (s^2/m^5)',P.hydraulic.Ksys; 'Line voltage (V)',P.motor.VllBase;
     'Base frequency (Hz)',P.motor.fBase; 'Pole pairs',P.motor.polePairs; 'Breakdown torque (N m)',P.motor.Tmax;
     'Breakdown slip',P.motor.sMax; 'Frequency limits (Hz)',sprintf('%g-%g',P.control.fMin,P.control.fMax);
     'Life step (h)',P.life.dt_h; 'Failure time range (h)',sprintf('%g-%g',P.life.failureRange_h);
     'Onset range (h)',sprintf('%g-%g',P.life.degradationStartRange_h);
     'Rate exponent range',sprintf('%g-%g',P.life.degradationRateExponentRange);
     'Noise fraction',P.life.noiseFraction; 'Trajectories per scenario',P.life.nTrajPerScenarioFull;
     'Random seed',P.life.rngSeed; 'V13 frequency law',double(P.control.useV13FrequencyLaw)};
T = cell2table(cellfun(@string,p,'UniformOutput',false),'VariableNames',{'Parameter','Value'});
saveTable_v20(T,'DT_Table_Parameters',wb);
% Dataset by scenario
M = struct2table(DS.meta); sc = string(P.scenarios(:)); n = numel(sc);
Tn=zeros(n,1); tmin=Tn; tmean=Tn; tmax=Tn; t0min=Tn; t0max=Tn; ns=Tn; ntr=Tn; nv=Tn; nte=Tn;
for k=1:n
    m = string(M.fault)==sc(k); Tn(k)=sum(m); tmin(k)=min(M.tFailure_h(m)); tmean(k)=mean(M.tFailure_h(m));
    tmax(k)=max(M.tFailure_h(m)); t0min(k)=min(M.degradationStart_h(m)); t0max(k)=max(M.degradationStart_h(m));
    ns(k)=sum(M.nSamples(m)); ntr(k)=sum(ismember(M.id(m),DS.trainIDs)); nv(k)=sum(ismember(M.id(m),DS.valIDs)); nte(k)=sum(ismember(M.id(m),DS.testIDs));
end
T = table(sc,Tn,ntr,nv,nte,tmin,tmean,tmax,t0min,t0max,ns,'VariableNames', ...
    {'Scenario','Trajectories','Train','Validation','Test','Tf_min_h','Tf_mean_h','Tf_max_h','t0_min_h','t0_max_h','Samples'});
T = [T; {"Total",sum(Tn),sum(ntr),sum(nv),sum(nte),NaN,NaN,NaN,NaN,NaN,sum(ns)}];
saveTable_v20(T,'DT_Table_Dataset_By_Scenario',wb); disp(T);
% Healthy operating point (zero biases)
par0 = struct('rateExponent',1,'speedBias',0,'hydBias',0,'amp',5,'freq',0.5);
O = simulateLifePoint_v13(P,'healthy',0,1,0,1,par0);
T = table(["Flow (L/s)";"Pump head (m)";"Load torque (N m)";"Slip";"Frequency (Hz)";"Motor speed (rad/s)";"Stator current (A)"], ...
    [O.flow_m3_s*1e3;O.pump_head_m;O.hydraulic_load_torque_Nm;O.slip;O.frequency_Hz;O.motor_speed_rad_s;O.stator_current_Aeq], ...
    'VariableNames',{'Quantity','Value'});
saveTable_v20(T,'DT_Table_Healthy_Operating_Point',wb); disp(T);
end
