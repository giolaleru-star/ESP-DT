function makeDigitalTwinFigures_v20(DS,P)
% MAKEDIGITALTWINFIGURES_V20  Figures documenting the digital twin:
%  DT_Fig01 pump calibration, fitted head curve, system curve, operating point
%  DT_Fig02 torque-slip characteristic (healthy and fully degraded motor)
%  DT_Fig03 degradation law for the configured range of rate exponents
%  DT_Fig04 fault signatures: steady-state observables versus D, per scenario
%  DT_Fig05 example life trajectories (flow, head, current, RUL)
%  DT_Fig06 failure time of every trajectory by scenario and partition
%  DT_Fig07 randomised onset and rate exponent of degraded trajectories
sc = P.scenarios; faults = sc(~strcmpi(sc,'healthy'));
cols = lines(numel(sc));
par0 = struct('rateExponent',1,'speedBias',0,'hydBias',0,'amp',5,'freq',0.5);
% ---- Fig 1: pump curve ----
w = P.pump.omegaRef; c = P.pump.headCoeff; q = linspace(0,max(P.pump.Qm),300);
H0 = simulateLifePoint_v13(P,'healthy',0,1,0,1,par0);
f = newFig_v20(800,520); hold on;
plot(P.pump.Qm*1e3,P.pump.Hm,'ko','MarkerFaceColor','k','DisplayName','REDA D2400 calibration points');
plot(q*1e3,c(1)*w^2+c(2)*w*q+c(3)*q.^2,'b-','DisplayName','Fitted H = a\omega^2 + b\omegaQ + cQ^2');
plot(q*1e3,P.hydraulic.Hstatic+P.hydraulic.Ksys*q.^2,'r--','DisplayName','System curve H_{st} + K_{sys}Q^2');
plot(H0.flow_m3_s*1e3,H0.pump_head_m,'gp','MarkerSize',14,'MarkerFaceColor','g','DisplayName','Healthy operating point');
xlabel('Flow rate (L/s)'); ylabel('Head (m)'); legend('Location','southwest'); grid on; box on;
title('Pump calibration and healthy operating point');
saveFig_v20(f,'DT_Fig01_Pump_Curve');
% ---- Fig 2: torque-slip ----
s = linspace(0,0.6,500); sm = P.motor.sMax;
f = newFig_v20(800,520); hold on;
for Sm = [0 0.35]
    Tm = P.motor.Tmax*max(0.35,1-Sm);
    plot(s,Tm*2*s*sm./(s.^2+sm^2),'DisplayName',sprintf('T_{max} = %.2f N m',Tm));
end
yline(H0.hydraulic_load_torque_Nm,'k--','Healthy load torque','LabelHorizontalAlignment','left');
xline(sm,':','s_{max}'); xlabel('Slip s'); ylabel('Electromagnetic torque (N m)');
legend('Location','northeast'); grid on; box on; title('Torque-slip characteristic (Kloss)');
saveFig_v20(f,'DT_Fig02_Torque_Slip');
% ---- Fig 3: degradation law ----
u = linspace(0,1,300); f = newFig_v20(700,480); hold on;
for g = [P.life.degradationRateExponentRange(1) 1 P.life.degradationRateExponentRange(2)]
    plot(u,u.^g,'DisplayName',sprintf('\\gamma = %.2f',g));
end
xlabel('Normalised life (t - t_0)/(T_f - t_0)'); ylabel('Degradation state D'); legend('Location','northwest');
grid on; box on; title('Degradation law');
saveFig_v20(f,'DT_Fig03_Degradation_Law');
% ---- Fig 4: fault signatures ----
Dg = linspace(0,1,21);
vars = {'flow_m3_s',1e3,'Flow (L/s)';'pump_head_m',1,'Pump head (m)';'stator_current_Aeq',1,'Stator current (A)';
        'slip',1,'Slip';'shaftRMS',1,'Shaft RMS indicator';'relativeSpeedRMS',1,'Relative-speed RMS'};
f = newFig_v20(1100,900); tl = tiledlayout(3,2,'TileSpacing','compact','Padding','compact');
for v = 1:size(vars,1)
    nexttile; hold on;
    for k = 1:numel(faults)
        y = arrayfun(@(d) getfield(simulateLifePoint_v13(P,faults{k},d,1,0,7,par0),vars{v,1}),Dg); %#ok<GFLD>
        plot(Dg,y*vars{v,2},'Color',cols(k+1,:),'DisplayName',char(prettyClass_v20(faults{k})));
    end
    xlabel('Degradation state D'); ylabel(vars{v,3}); grid on; box on;
    if v==1, legend('Location','southwest','FontSize',9); end
end
title(tl,'Steady-state fault signatures');
saveFig_v20(f,'DT_Fig04_Fault_Signatures');
% ---- Fig 5: example trajectories ----
f = newFig_v20(1100,750); tiledlayout(2,2,'TileSpacing','compact','Padding','compact');
pick = zeros(numel(sc),1);
for k=1:numel(sc), pick(k) = find(strcmpi({DS.meta.fault},sc{k}),1); end
lab = {'flow_m3_s',1e3,'Flow (L/s)';'pump_head_m',1,'Pump head (m)';'stator_current_Aeq',1,'Stator current (A)';'RUL_h',1,'RUL label (h)'};
for v=1:4
    nexttile; hold on;
    for k=1:numel(sc)
        T = DS.trajectories{pick(k)};
        plot(T.time_h,T.(lab{v,1})*lab{v,2},'Color',cols(k,:),'DisplayName',char(prettyClass_v20(sc{k})));
    end
    xlabel('Time (h)'); ylabel(lab{v,3}); grid on; box on;
    if v==1, legend('Location','southwest','FontSize',9); end
end
saveFig_v20(f,'DT_Fig05_Example_Trajectories');
% ---- Fig 6 & 7: dataset statistics ----
M = struct2table(DS.meta); part = strings(height(M),1);
part(ismember(M.id,DS.trainIDs))="train"; part(ismember(M.id,DS.valIDs))="validation"; part(ismember(M.id,DS.testIDs))="test";
f = newFig_v20(900,520); hold on; mk = {'o','s','^'}; pn = ["train","validation","test"];
for j=1:3
    k = part==pn(j); [~,sIdx] = ismember(string(M.fault(k)),string(sc));
    scatter(M.tFailure_h(k),sIdx+0.15*(j-2),40,'filled',mk{j},'DisplayName',char(pn(j)));
end
yticks(1:numel(sc)); yticklabels(prettyClass_v20(sc)); xlabel('Failure time T_f (h)');
legend('Location','eastoutside'); grid on; box on; title('Failure time of each trajectory');
saveFig_v20(f,'DT_Fig06_Failure_Times');
k = ~M.isHealthy;
f = newFig_v20(750,520); scatter(M.degradationStart_h(k),M.rateExponent(k),45,M.tFailure_h(k),'filled');
cb = colorbar; cb.Label.String = 'T_f (h)'; xlabel('Degradation onset t_0 (h)'); ylabel('Rate exponent \gamma');
grid on; box on; title('Randomised degradation parameters');
saveFig_v20(f,'DT_Fig07_Degradation_Parameters');
end
