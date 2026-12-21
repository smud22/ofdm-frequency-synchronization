function truth = evaluate(model, timeS)
% Расчёт истинных физических величин в заданные моменты прохода

% Входные аргументы
% model — модель прохода с генераторами (lls.scenario.makeRun) или без них (lls.config.validate)
% timeS — момент времени или вектор моментов от 0 до model.timing.durationS включительно, с

% Выходные аргументы
% truth — данные о движении из lls.physics.trajectory с дополнительными столбцами
%  dopplerHz — доплеровский сдвиг, Гц
%  dopplerRateHzPerS — скорость изменения доплеровского сдвига, Гц/с
%  dopplerPhaseRad — набег фазы из-за движения поезда, рад

% Если модель создана через lls.scenario.makeRun, в truth также входят
%  oscHz — рассогласование частот генераторов, Гц
%  oscPhaseRad — набег фазы из-за рассогласования генераторов, рад
%  cfoHz — полный CFO, Гц
%  cfoRateHzPerS — скорость изменения полного CFO, Гц/с
%  phaseRad — развёрнутая фаза канала с учётом начальной фазы, рад

truth = lls.physics.trajectory(model, timeS);
r0 = model.track.initialRangeM;
[fD, rateD, phaseD] = lls.physics.doppler(model.site, truth, model.wave.fcHz, r0);
truth.dopplerHz = fD;
truth.dopplerRateHzPerS = rateD;
truth.dopplerPhaseRad = phaseD;

if ~isfield(model, 'runId')
    return
end

[truth.oscHz, truth.oscPhaseRad] = lls.physics.oscillator(model.osc, truth.timeS);
truth.cfoHz = truth.dopplerHz + truth.oscHz;
truth.cfoRateHzPerS = truth.dopplerRateHzPerS + model.osc.driftHzPerS;
truth.phaseRad = model.initialPhaseRad + truth.dopplerPhaseRad + truth.oscPhaseRad;
end
