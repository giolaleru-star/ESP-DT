function O = pumpOperatingPoint_v13(P,scenario,D,omega,hydBias)
% Solve the calibrated pump/system operating point at the supplied speed.
S = faultState_v13(P,scenario,D);

omega = max(1,omega);
c = P.pump.headCoeff;
% Restrict the operating solution to the supplied calibration range. This
% prevents unsupported extrapolation beyond the six manufacturer points.
Qmin = min(P.pump.Qm);
Qmax = max(P.pump.Qm);
Qgrid = linspace(Qmin,Qmax,1200)';
Hbase = c(1)*omega^2 + c(2)*omega.*Qgrid + c(3)*Qgrid.^2;
Hbase = max(Hbase,0);
pumpFactor = max(0.15,1-S.headLoss);
Hpump = Hbase*pumpFactor;
K = P.hydraulic.Ksys*(1+S.hydLoss);
Hsys = (P.hydraulic.Hstatic + K*Qgrid.^2)*(1+hydBias);

[~,idx] = min(abs(Hpump-Hsys));
Q = Qgrid(idx);
obj = @(q) (c(1)*omega^2+c(2)*omega*q+c(3)*q.^2)*pumpFactor - ...
    (P.hydraulic.Hstatic+K*q.^2)*(1+hydBias);
q1=max(Qmin,Q-2e-5); q2=min(Qmax,Q+2e-5);
try
    Q = fminbnd(@(q) obj(q).^2,q1,q2);
catch
end

H = max(0,(c(1)*omega^2+c(2)*omega*Q+c(3)*Q^2)*pumpFactor);
Hs = max(0,(P.hydraulic.Hstatic+K*Q^2)*(1+hydBias));
etaHyd = max(0.35,P.pump.eta0*(1-S.etaLoss));
Thyd = P.pump.rho*P.pump.g*Q*H/(etaHyd*omega);
Tloss = P.motor.Dp*omega + S.bearingLoss*(0.10 + 0.15*omega/P.pump.omegaRef);
Tload = Thyd + Tloss;

O = struct('wp',omega,'Q',Q,'H',H,'Hsys',Hs,'etaHyd',etaHyd,...
    'Tload',Tload,'Thyd',Thyd,'Tloss',Tloss,'curveResidual',abs(H-Hs),...
    'calibrationRange',[Qmin Qmax]);
end
