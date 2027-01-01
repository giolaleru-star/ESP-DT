function E = electricalPoint_v13(P,omegaTarget,Tload,D,scenario,phase)
% ELECTRICALPOINT_V13
% Quasi-steady induction-motor operating point with explicit torque balance.
% The electrical state is solved from the pump mechanical load rather than
% prescribing an arbitrary slip. This keeps speed, slip, torque and current
% physically coupled at each life-scale observation.

S = faultState_v13(P,scenario,D);

% Motor torque capability decreases with motor-related degradation.
Tmax = P.motor.Tmax*max(0.35,1-S.motorLoss);
sMax = P.motor.sMax;
Treq = max(0,Tload);

% Stable (low-slip) branch of the torque-slip curve.
% T(s)=Tmax*2*s*sMax/(s^2+sMax^2), 0<=s<=sMax.
if Treq >= Tmax
    s = sMax;
    overload = true;
    Te = Tmax;
else
    overload = false;
    disc = max(0,Tmax^2*sMax^2 - Treq^2*sMax^2);
    % Closed-form low-slip solution.
    s = (Tmax*sMax - sqrt(disc))/max(Treq,eps);
    s = min(sMax,max(1e-5,s));
    Te = Tmax*(2*s*sMax)/(s^2+sMax^2);
end

% Scalar V/f controller chooses the frequency required to achieve the
% requested mechanical speed at the solved slip.
if isfield(P.control,'fixFrequencyCommand') && P.control.fixFrequencyCommand
    f = omegaTarget*P.motor.polePairs/(2*pi*max(1-s,eps));
else
    f = omegaTarget*(1-s)*P.motor.polePairs/(2*pi);   % as used for the thesis dataset
end
f = min(P.control.fMax,max(P.control.fMin,f));
omegaSync = 2*pi*f/P.motor.polePairs;
wm = omegaSync*(1-s);

% If the frequency limit prevents exact speed tracking, retain the resulting
% physical speed and report the deviation rather than hiding it.
eta = max(0.55,P.motor.etaMotor*(1-S.etaLoss));
pf = P.motor.pf;
Pmech = max(0,Te*wm);
Iactive = Pmech/(sqrt(3)*max(P.motor.VllBase*(f/P.motor.fBase),eps)*eta*pf);
Is = sqrt(P.motor.magnetizingCurrent_A^2 + Iactive^2);
Is = Is*(1+S.currentGain);

Vll = P.motor.VllBase*(f/P.motor.fBase);
Vll = max(0.85*P.motor.VllBase,min(1.05*P.motor.VllBase,Vll));
Pin = sqrt(3)*Vll*Is*pf;
etaElec = min(0.98,max(0.40,Pmech/max(Pin,eps)));

E = struct('wm',wm,'Te',Te,'Is',Is,'I2',max(0.05,0.45*Is),...
    'Vll',Vll,'fcmd',f,'omegaRef',P.control.omegaRef,'slip',s,...
    'Pin',Pin,'Pmech',Pmech,'etaElec',etaElec,'phase',phase,...
    'Tmax',Tmax,'Treq',Treq,'overload',overload,...
    'torqueResidual',Te-Treq);
end
