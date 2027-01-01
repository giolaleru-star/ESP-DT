function O = simulateLifePoint_v13(P,scenario,t_h,Tf_h,tStart_h,seed,params)
rng(seed,'twister');

if strcmpi(scenario,'healthy')
    D = 0;
else
    u = (t_h-tStart_h)/max(Tf_h-tStart_h,eps);
    D = min(1,max(0,u)^params.rateExponent);
end

S = faultState_v13(P,scenario,D);
speedBias = params.speedBias;
hydBias = params.hydBias;
phase = 2*pi*params.freq*(mod(t_h,1)*3600);

% Fixed-point coupling between pump operating point and induction-motor
% operating point. At convergence, motor speed is the speed used by the pump.
omega = P.control.omegaRef + speedBias;
for it=1:12 %#ok<NASGU>
    Opm = pumpOperatingPoint_v13(P,scenario,D,omega,hydBias);
    E = electricalPoint_v13(P,omega,Opm.Tload,D,scenario,phase);
    omegaNew = 0.65*E.wm + 0.35*omega;
    if abs(omegaNew-omega)<1e-7
        omega=omegaNew;
        break;
    end
    omega=omegaNew;
end
Opm = pumpOperatingPoint_v13(P,scenario,D,omega,hydBias);
E = electricalPoint_v13(P,omega,Opm.Tload,D,scenario,phase);

% Shaft observables share the same degradation state but contain fast-scale
% excitation/noise represented through equivalent RMS quantities.
relRMS = 0.015 + 0.060*S.vibrationGain + 0.010*S.dampingGain;
shaftRMS = 0.010 + 0.025*S.vibrationGain + 0.015*S.stiffnessLoss;
speedRMS = 0.008 + 0.015*S.vibrationGain + 0.010*S.bearingLoss;
rel = relRMS*sin(phase) + 0.003*randn;
twist = (0.0008 + 0.002*S.stiffnessLoss)*sin(phase) + 0.0002*randn;

% Shaft torque is the motor torque less the explicitly modelled bearing/
% damping loss; it remains non-negative by construction.
shaftTorque = max(0,E.Te - S.bearingLoss - P.motor.Dp*max(E.wm,0));
noise = P.life.noiseFraction;

O = struct();
O.time_h = t_h;
O.degradation_D = D;
O.motor_speed_rad_s = max(0,E.wm*(1+noise*randn));
O.pump_speed_rad_s = max(0,Opm.wp*(1+noise*randn));
O.relative_shaft_speed_rad_s = rel;
O.shaft_twist_rad = twist;
O.flow_m3_s = max(0,Opm.Q*(1+noise*randn));
O.pump_head_m = max(0,Opm.H*(1+noise*randn));
O.system_head_m = max(0,Opm.Hsys*(1+noise*randn));
O.electromagnetic_torque_Nm = max(0,E.Te*(1+noise*randn));
O.hydraulic_load_torque_Nm = max(0,Opm.Tload*(1+noise*randn));
O.shaft_torque_Nm = max(0,shaftTorque*(1+noise*randn));
O.stator_current_Aeq = max(0,E.Is*(1+noise*randn));
O.rotor_current_Aeq = max(0,E.I2*(1+noise*randn));
O.line_voltage_Vrms = max(0,E.Vll*(1+noise*randn));
O.frequency_Hz = max(0,E.fcmd*(1+noise*randn));
O.slip = max(0,min(P.failure.maxSlip,E.slip*(1+noise*randn)));
O.hydraulic_efficiency = max(0,min(0.99,Opm.etaHyd*(1+noise*randn)));
O.speed_reference_rad_s = E.omegaRef;
O.speedRMS = max(0,speedRMS*(1+0.05*randn));
O.shaftRMS = max(0,shaftRMS*(1+0.05*randn));
O.relativeSpeedRMS = max(0,relRMS*(1+0.05*randn));

% EOL audit indicator. D=1 is the synthetic life-limit condition; additional
% physical indicators are retained for diagnostics and never silently alter
% the prescribed failure time.
currentHealthy = P.motor.magnetizingCurrent_A + ...
    P.motor.Tmax*0.10/(sqrt(3)*P.motor.VllBase*P.motor.etaMotor*P.motor.pf);
currentLimit = P.failure.maxCurrentMultiplier*currentHealthy;
O.failureIndex = max([D, ...
    double(O.flow_m3_s < P.failure.minFlowFraction*max(P.pump.Qm)), ...
    double(O.slip > P.failure.maxSlip), ...
    double(O.stator_current_Aeq > currentLimit), ...
    double(abs(O.motor_speed_rad_s-P.control.omegaRef)/P.control.omegaRef > ...
    P.failure.maxSpeedDeviationFraction), ...
    double(E.overload)]);
O.torque_balance_residual_Nm = E.torqueResidual;
O.motor_overload = double(E.overload);
end
