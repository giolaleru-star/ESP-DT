function DT_Thesis_Figures(DS,P,out)
% DT_THESIS_FIGURES  Figures and tables that document the digital-twin dataset
% (research gap 5: scarcity of labelled run-to-failure ESP data).
sc = P.scenarios; n = numel(DS.trajectories);
meta = struct2table(DS.meta);
split = strings(n,1); split(DS.trainIDs) = "train"; split(DS.valIDs) = "validation"; split(DS.testIDs) = "test";
fault = strings(n,1); Tf = zeros(n,1); N = zeros(n,1); t0 = nan(n,1); g = nan(n,1);
for i = 1:n
    T = DS.trajectories{i}; fault(i) = string(T.fault(1)); Tf(i) = T.failure_time_h(1);
    N(i) = height(T); t0(i) = T.degradation_start_h(1); g(i) = T.rate_exponent(1);
end
% ---- Table: dataset by scenario ----
rows = [];
for k = 1:numel(sc)
    s = fault==sc{k};
    rows = [rows; table(string(sc{k}),sum(s),sum(s&split=="train"),sum(s&split=="validation"),sum(s&split=="test"), ...
        min(Tf(s)),mean(Tf(s)),max(Tf(s)),min(t0(s)),max(t0(s)),sum(N(s)), ...
        'VariableNames',{'Scenario','Trajectories','Train','Validation','Test','Tf_min_h','Tf_mean_h','Tf_max_h','Onset_min_h','Onset_max_h','Samples'})]; %#ok<AGROW>
end
writetable(rows,fullfile(out,'DT_Table_Dataset_By_Scenario.csv'));
writeTextFile(fullfile(out,'DT_Dataset_Summary.txt'),{ ...
    sprintf('Trajectories: %d (train %d, validation %d, test %d)',n,numel(DS.trainIDs),numel(DS.valIDs),numel(DS.testIDs)), ...
    sprintf('Samples: %d (healthy %d, degraded %d)',sum(N),sum(N(fault=="healthy")),sum(N(fault~="healthy"))), ...
    sprintf('Sampling interval: %.2f h; failure range %g-%g h; onset range %g-%g h', ...
        P.life.dt_h,P.life.failureRange_h,P.life.degradationStartRange_h), ...
    sprintf('Frequency-command correction applied: %d',P.control.fixFrequencyCommand)});
% ---- Figure: failure time per trajectory and partition ----
f = figure('Position',[80 80 1100 420]);
subplot(1,2,1); hold on; cols = lines(3); sp = ["train","validation","test"];
for j = 1:3
    for k = 1:numel(sc)
        s = fault==sc{k} & split==sp(j);
        scatter(Tf(s),k+0.15*(j-2)+0*Tf(s),30,cols(j,:),'filled');
    end
end
yticks(1:numel(sc)); yticklabels(strrep(sc,'_',' ')); xlabel('Failure time T_f (h)');
legend(sp,'Location','southoutside','Orientation','horizontal'); grid on; title('Failure time of every trajectory');
subplot(1,2,2); d = fault~="healthy"; scatter(t0(d),g(d),30,Tf(d),'filled'); cb = colorbar; cb.Label.String = 'T_f (h)';
xlabel('Degradation onset t_0 (h)'); ylabel('Rate exponent \gamma'); grid on; title('Randomised degradation parameters');
savePNG(f,out,'DT_Fig_Dataset_Statistics');
% ---- Figure: fault signatures from the generated data (median over trajectories vs normalised life) ----
ch = {'flow_m3_s','pump_head_m','stator_current_Aeq','slip','shaftRMS','relativeSpeedRMS'};
lab = {'Flow (m^3/s)','Pump head (m)','Stator current (A)','Slip','Shaft RMS','Relative-speed RMS'};
u = linspace(0,1,101); f = figure('Position',[60 60 1200 700]);
for c = 1:numel(ch)
    subplot(2,3,c); hold on;
    for k = 1:numel(sc)
        ids = find(fault==sc{k}); Y = nan(numel(ids),numel(u));
        for q = 1:numel(ids)
            T = DS.trajectories{ids(q)}; x = T.time_h/T.time_h(end);
            [x,iu] = unique(x); Y(q,:) = interp1(x,T.(ch{c})(iu),u,'linear','extrap');
        end
        plot(u,median(Y,1,'omitnan'),'LineWidth',1.4);
    end
    xlabel('Normalised life t/T_f'); ylabel(lab{c}); grid on;
    if c==1, legend(strrep(sc,'_',' '),'Location','best','FontSize',7); end
end
sgtitle('Fault signatures in the generated observables (median of 20 trajectories)');
savePNG(f,out,'DT_Fig_Fault_Signatures');
% ---- Figure: example trajectories with RUL labels ----
f = figure('Position',[60 60 1100 650]); ex = [];
for k = 1:numel(sc), ex(end+1) = find(fault==sc{k},1); end %#ok<AGROW>
vars = {'flow_m3_s','pump_head_m','stator_current_Aeq','RUL_h'}; vl = {'Flow (m^3/s)','Pump head (m)','Stator current (A)','RUL (h)'};
for c = 1:4
    subplot(2,2,c); hold on;
    for q = ex, T = DS.trajectories{q}; plot(T.time_h,T.(vars{c})); end
    xlabel('Time (h)'); ylabel(vl{c}); grid on;
end
legend(strrep(sc,'_',' '),'Location','best','FontSize',7);
savePNG(f,out,'DT_Fig_Example_Trajectories');
% ---- Figure: pump curve, system curve and torque-slip characteristic (model equations) ----
a = P.pump.headCoeff; w = P.pump.omegaRef; q = linspace(0,max(P.pump.Qm),200);
f = figure('Position',[60 60 1100 420]);
subplot(1,2,1); plot(P.pump.Qm*1e3,P.pump.Hm,'ko','MarkerFaceColor','k'); hold on;
plot(q*1e3,a(1)*w^2+a(2)*w*q+a(3)*q.^2,'b-','LineWidth',1.4);
plot(q*1e3,P.hydraulic.Hstatic+P.hydraulic.Ksys*q.^2,'r--','LineWidth',1.4);
xlabel('Flow (L/s)'); ylabel('Head (m)'); legend('REDA D2400 data','Fitted H_p(Q,\omega)','System curve','Location','southwest'); grid on;
subplot(1,2,2); s = linspace(0,0.6,400); sm = P.motor.sMax;
plot(s,P.motor.Tmax*2*s*sm./(s.^2+sm^2),'LineWidth',1.4); hold on;
plot(s,P.motor.Tmax*0.65*2*s*sm./(s.^2+sm^2),'LineWidth',1.4); xline(sm,':');
xlabel('Slip s'); ylabel('T_e (N m)'); legend('Healthy','Motor fault, D = 1'); grid on;
savePNG(f,out,'DT_Fig_Pump_and_Motor_Model');
% ---- Figure: healthy operating point check (frequency and speed channels) ----
h = find(fault=="healthy",1); T = DS.trajectories{h};
f = figure('Position',[60 60 1000 360]);
subplot(1,2,1); plot(T.time_h,T.frequency_Hz); ylabel('Frequency (Hz)'); xlabel('Time (h)'); grid on;
subplot(1,2,2); plot(T.time_h,T.motor_speed_rad_s); hold on; plot(T.time_h,T.speed_reference_rad_s,'--');
ylabel('Speed (rad/s)'); xlabel('Time (h)'); legend('Motor speed','Reference'); grid on;
savePNG(f,out,'DT_Fig_Healthy_Speed_Frequency');
end
