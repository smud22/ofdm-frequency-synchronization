function model = makeRun(cfg, runId)
% Подготовка одного прохода с воспроизводимыми параметрами генераторов

% Выходные аргументы
% model — модель из lls.config.validate с дополнительными полями
%  runId — номер прогона
%  osc.offsetHz — рассогласование частот генераторов при t = 0, Гц
%  osc.driftHzPerS — скорость дрейфа, постоянная на всём проходе, Гц/с

model = lls.config.validate(cfg);
model.runId = runId;

% Отдельный подпоток для каждого прохода
stream = RandStream('mrg32k3a', 'Seed', cfg.osc.seed);
stream.Substream = runId;

model.osc.offsetHz = (2 * rand(stream) - 1) * cfg.osc.maxOffsetHz;
model.osc.driftHzPerS = (2 * rand(stream) - 1) * cfg.osc.maxDriftHzPerS;
end
