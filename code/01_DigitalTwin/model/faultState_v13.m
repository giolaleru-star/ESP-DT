function S = faultState_v13(P,scenario,D)
S = struct('headLoss',0,'etaLoss',0,'hydLoss',0,'bearingLoss',0,...
    'motorLoss',0,'shaftLoss',0,'stiffnessLoss',0,'dampingGain',0,...
    'vibrationGain',0,'currentGain',0);

switch lower(scenario)
    case 'healthy'
    case 'pump_wear'
        S.headLoss = P.fault.pump_wear.headLoss*D;
        S.etaLoss = P.fault.pump_wear.etaLoss*D;
    case 'scaling'
        S.hydLoss = P.fault.scaling.lossGain*D;
    case 'bearing_wear'
        S.bearingLoss = P.fault.bearing_wear.torqueLoss*D;
        S.vibrationGain = P.fault.bearing_wear.vibrationGain*D;
    case 'motor_electrical'
        S.motorLoss = P.fault.motor_electrical.torqueCapabilityLoss*D;
        S.etaLoss = P.fault.motor_electrical.etaLoss*D;
        S.currentGain = P.fault.motor_electrical.currentGain*D;
    case 'shaft_degradation'
        S.stiffnessLoss = P.fault.shaft_degradation.stiffnessLoss*D;
        S.dampingGain = P.fault.shaft_degradation.dampingGain*D;
        S.vibrationGain = 0.7*D;
    case 'combined'
        S.headLoss = P.fault.combined.pumpHeadLoss*D;
        S.hydLoss = P.fault.combined.scalingGain*D;
        S.bearingLoss = P.fault.combined.bearingLoss*D;
        S.motorLoss = P.fault.combined.motorLoss*D;
        S.stiffnessLoss = P.fault.combined.shaftLoss*D;
        S.dampingGain = 0.5*D;
        S.vibrationGain = 0.8*D;
        S.currentGain = 0.15*D;
    otherwise
        error('Unknown scenario: %s',scenario);
end
end
