function DS = generateCore_v13(P,nps,mode)
rng(P.life.rngSeed,'twister');
sc = P.scenarios;
N = numel(sc)*nps;

traj = cell(N,1);
meta = repmat(struct('id',0,'fault','','scenarioIndex',0,'isHealthy',false,...
    'rulEligible',false,'tFailure_h',NaN,'degradationStart_h',NaN,...
    'nSamples',0,'rateExponent',NaN,'speedBias',NaN,'hydBias',NaN,...
    'excAmp',NaN,'excFreq',NaN),N,1);

q=0;
fprintf('=== ESP DIGITAL TWIN v13 %s DATASET ===\n',upper(mode));
fprintf('Scenarios: %d | trajectories/scenario: %d | total: %d\n',numel(sc),nps,N);

names = {'time_h','motor_speed_rad_s','pump_speed_rad_s',...
'relative_shaft_speed_rad_s','shaft_twist_rad','flow_m3_s','pump_head_m',...
'system_head_m','electromagnetic_torque_Nm','hydraulic_load_torque_Nm',...
'shaft_torque_Nm','stator_current_Aeq','rotor_current_Aeq','line_voltage_Vrms',...
'frequency_Hz','slip','hydraulic_efficiency','speed_reference_rad_s',...
'speedRMS','shaftRMS','relativeSpeedRMS','degradation_D','RUL_h','failure_flag',...
'failureIndex','torque_balance_residual_Nm','motor_overload'};

for s=1:numel(sc)
    for r=1:nps
        q=q+1;
        name=sc{s};
        healthy=strcmpi(name,'healthy');

        if healthy
            Tf=max(P.life.failureRange_h);
            t0=NaN;
        else
            Tf=randRange_v13(P.life.failureRange_h);
            t0=randRange_v13(P.life.degradationStartRange_h);
        end

        params=struct( ...
            'rateExponent',randRange_v13(P.life.degradationRateExponentRange),...
            'speedBias',randRange_v13(P.life.speedBiasRange),...
            'hydBias',randRange_v13(P.life.hydraulicBiasRange),...
            'amp',randRange_v13(P.life.excitationAmplitudeRange),...
            'freq',randRange_v13(P.life.excitationFrequencyRange));

        t=(0:P.life.dt_h:Tf)';
        if abs(t(end)-Tf)>1e-10, t=[t;Tf]; end
        rows=numel(t);
        M=zeros(rows,numel(names));

        for j=1:rows
            if healthy, rnow=NaN; else, rnow=max(Tf-t(j),0); end
            O=simulateLifePoint_v13(P,name,t(j),Tf,t0,100000*q+j,params);
            vals=[O.time_h,O.motor_speed_rad_s,O.pump_speed_rad_s,...
                O.relative_shaft_speed_rad_s,O.shaft_twist_rad,O.flow_m3_s,...
                O.pump_head_m,O.system_head_m,O.electromagnetic_torque_Nm,...
                O.hydraulic_load_torque_Nm,O.shaft_torque_Nm,...
                O.stator_current_Aeq,O.rotor_current_Aeq,O.line_voltage_Vrms,...
                O.frequency_Hz,O.slip,O.hydraulic_efficiency,...
                O.speed_reference_rad_s,O.speedRMS,O.shaftRMS,O.relativeSpeedRMS,...
                O.degradation_D,rnow,double(~healthy && rnow<=1e-12),O.failureIndex,...
                O.torque_balance_residual_Nm,O.motor_overload];
            M(j,:)=vals;
        end

        T=array2table(M,'VariableNames',names);
        T.trajectory_id=repmat(q,rows,1);
        T.fault=repmat(string(name),rows,1);
        T.failure_time_h=repmat(Tf,rows,1);
        T.degradation_start_h=repmat(t0,rows,1);
        T.rate_exponent=repmat(params.rateExponent,rows,1);
        T.speed_bias=repmat(params.speedBias,rows,1);
        T.hydraulic_bias=repmat(params.hydBias,rows,1);
        T.excitation_amplitude=repmat(params.amp,rows,1);
        T.excitation_frequency=repmat(params.freq,rows,1);

        traj{q}=T;
        meta(q)=struct('id',q,'fault',name,'scenarioIndex',s,...
            'isHealthy',healthy,'rulEligible',~healthy,'tFailure_h',Tf,...
            'degradationStart_h',t0,'nSamples',rows,...
            'rateExponent',params.rateExponent,'speedBias',params.speedBias,...
            'hydBias',params.hydBias,'excAmp',params.amp,'excFreq',params.freq);

        fprintf('Generated %3d/%3d: %-18s | Tf=%7.3f h | samples=%d\n',...
            q,N,name,Tf,rows);
    end
end

trainIDs=[]; valIDs=[]; testIDs=[]; rulIDs=[];
for s=1:numel(sc)
    ids=find([meta.scenarioIndex]==s);
    ids=ids(randperm(numel(ids)));
    n=numel(ids);
    if n>=10
        ntr=round(P.dataset.trainFraction*n);
        nv=round(P.dataset.valFraction*n);
        ntr=max(1,min(n-2,ntr));
        nv=max(1,min(n-ntr-1,nv));
    else
        % Pilot: force one trajectory into each partition when n=3.
        ntr=max(1,floor(P.dataset.trainFraction*n));
        nv=1;
        if ntr+nv>=n, ntr=n-2; end
    end
    trainIDs=[trainIDs;ids(1:ntr)'];
    valIDs=[valIDs;ids(ntr+1:ntr+nv)'];
    testIDs=[testIDs;ids(ntr+nv+1:end)'];
    if s>1, rulIDs=[rulIDs;ids(:)]; end
end

DS=struct('version','v13','mode',mode,'trajectories',{traj},...
    'meta',meta,'trainIDs',sort(trainIDs),'valIDs',sort(valIDs),...
    'testIDs',sort(testIDs),'rulIDs',sort(rulIDs),...
    'rulTrainIDs',intersect(trainIDs,rulIDs),...
    'rulValIDs',intersect(valIDs,rulIDs),...
    'rulTestIDs',intersect(testIDs,rulIDs),'P',P);
end

function x=randRange_v13(a)
x=a(1)+(a(2)-a(1))*rand;
end
