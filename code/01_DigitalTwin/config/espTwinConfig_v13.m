function P = espTwinConfig_v13()
% ESP DIGITAL TWIN v13
% Coupled life-scale ESP model configuration.

root = fileparts(fileparts(mfilename('fullpath')));
P.root = root;
P.version = 'v13';

% ---------------- Pump calibration supplied by the ESP testing-facility source
P.pump.Qm = [0 0.0005787 0.0011574 0.0017360 0.0028935 0.0034722]';
P.pump.Hm = [7.50 7.49 7.00 6.80 5.90 5.50]';
P.pump.omegaRef = 305;
P.pump.headCoeff = [8.12931531923439e-05 -1.02338324885714 -84130.6405423323];
P.pump.eta0 = 0.70;
P.pump.rho = 1000;
P.pump.g = 9.81;

% Baseline hydraulic-system representation. The source model includes
% friction, elevation, velocity/local losses and valves. Here the installed
% system is represented by a calibrated quadratic resistance curve.
P.hydraulic.Hstatic = 0.15;
P.hydraulic.Ksys = 5.00e5;
P.hydraulic.scalingGain = 2.00;

% ---------------- Motor / shaft
P.motor.VllBase = 440;
P.motor.fBase = 50;
P.motor.polePairs = 1;
P.motor.Rs = 6;
P.motor.Rr = 6;
P.motor.Lm = 0.5;
P.motor.Lls = 0.03;
P.motor.Llr = 0.03;
P.motor.Jm = 0.4;
P.motor.Jp = 0.4;
P.motor.Dm = 1e-3;
P.motor.Dp = 1e-3;
P.motor.ks = 2.5;
P.motor.cs = 0.05;

% Engineering induction-motor torque-slip parameters. These are explicit
% model parameters, not claimed manufacturer data.
P.motor.Tmax = 3.80;
P.motor.sMax = 0.12;
P.motor.magnetizingCurrent_A = 1.80;
P.motor.pf = 0.82;
P.motor.etaMotor = 0.86;

% ---------------- Scalar control
P.control.omegaRef = 305;
P.control.fBaseCmd = 48.75;
P.control.fMin = 47;
P.control.fMax = 52;
P.control.voltageBoost = 0;

% ---------------- Fault gains
P.fault.pump_wear.headLoss = 0.25;
P.fault.pump_wear.etaLoss = 0.20;

P.fault.scaling.lossGain = 2.50;

P.fault.bearing_wear.torqueLoss = 0.12;
P.fault.bearing_wear.vibrationGain = 1.00;

P.fault.motor_electrical.torqueCapabilityLoss = 0.35;
P.fault.motor_electrical.etaLoss = 0.18;
P.fault.motor_electrical.currentGain = 0.30;

P.fault.shaft_degradation.stiffnessLoss = 0.65;
P.fault.shaft_degradation.dampingGain = 0.80;
P.fault.shaft_degradation.torsionGain = 1.00;

P.fault.combined.pumpHeadLoss = 0.18;
P.fault.combined.scalingGain = 1.50;
P.fault.combined.bearingLoss = 0.08;
P.fault.combined.motorLoss = 0.20;
P.fault.combined.shaftLoss = 0.45;

% ---------------- Life scale
P.life.dt_h = 0.10;
P.life.failureRange_h = [45 90];
P.life.degradationStartRange_h = [3 8];
P.life.fastWindow_s = 12;
P.life.fastDt_s = 0.01;
P.life.nTrajPerScenarioPilot = 3;
P.life.nTrajPerScenarioFull = 20;
P.life.rngSeed = 42;

% Randomized nuisance parameters across trajectories
P.life.speedBiasRange = [-0.8 0.8];
P.life.hydraulicBiasRange = [-0.03 0.03];
P.life.degradationRateExponentRange = [0.85 1.20];
P.life.excitationAmplitudeRange = [3 7];
P.life.excitationFrequencyRange = [0.45 0.60];
P.life.noiseFraction = 0.0025;

% ---------------- Failure rules
P.failure.D_threshold = 1;
P.failure.minFlowFraction = 0.25;
P.failure.maxSlip = 0.15;
P.failure.maxCurrentMultiplier = 1.80;
P.failure.maxSpeedDeviationFraction = 0.08;

% ---------------- Dataset partition
% Applied independently within each scenario at trajectory level.
% For the final 20 trajectories/scenario this gives 14 train, 3 validation,
% and 3 test trajectories per scenario: 98/21/21 overall.
P.dataset.trainFraction = 0.70;
P.dataset.valFraction = 0.15;
P.dataset.testFraction = 0.15;

P.scenarios = {'healthy','pump_wear','scaling','bearing_wear', ...
               'motor_electrical','shaft_degradation','combined'};

P.outputRoot = fullfile(root,'results');
if ~isempty(getenv('ESP_WORK_DT')), P.outputRoot = getenv('ESP_WORK_DT'); end
% Frequency-command option (see thesis Section 3.2.4). false = generation used in the thesis;
% true = corrected command f = omega*p/(2*pi*(1-s)), which tracks the reference speed.
P.control.fixFrequencyCommand = strcmp(getenv('ESP_FIX_FREQ'),'1');
if ~exist(P.outputRoot,'dir'), mkdir(P.outputRoot); end
end
