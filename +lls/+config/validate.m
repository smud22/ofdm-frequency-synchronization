function model = validate(cfg)
% Проверка параметров и подготовка модели одного прохода


% Выходные аргументы
% model — копия cfg с рассчитанными полями
%  track.speedMps — скорость поезда, м/с
%  track.initialRangeM — дальность до БС при t = 0, м
%  timing.fsHz — частота дискретизации, Гц
%  timing.durationS — длительность прохода, с
%  timing.traverseS — время прохождения поезда напротив БС от начала пути, с
%  timing.numSamples — число отсчётов сигнала за проход

if cfg.wave.fcHz <= 0 || cfg.wave.spacingHz <= 0 || cfg.wave.fftSize <= 0
    error('Несущая, шаг поднесущих и размер FFT должны быть положительными.');
end
if cfg.track.speedKmh <= 0
    error('Скорость поезда должна быть положительной.');
end
if cfg.track.xEndM <= cfg.track.xStartM
    error('Конец пути должен быть правее начала.');
end
if cfg.site.yM == 0
    error('БС должна находиться в стороне от пути.');
end
if cfg.osc.maxOffsetHz < 0 || cfg.osc.maxDriftHzPerS < 0
    error('Границы модулей рассогласования и дрейфа должны быть неотрицательными.');
end

model = cfg;
model.track.speedMps = cfg.track.speedKmh / 3.6;
model.track.initialRangeM = hypot(cfg.track.xStartM - cfg.site.xM, cfg.site.yM);
model.timing.fsHz = cfg.wave.fftSize * cfg.wave.spacingHz;
model.timing.durationS = (cfg.track.xEndM - cfg.track.xStartM) / model.track.speedMps;
model.timing.traverseS = (cfg.site.xM - cfg.track.xStartM) / model.track.speedMps;

% Сигнал занимает интервал [0, T), а конечную точку траектории
% можно запросить по времени, даже если T не лежит на сетке отсчётов
count = model.timing.durationS * model.timing.fsHz;
if abs(count - round(count)) <= 2 * eps(count)
    count = round(count);
end
model.timing.numSamples = ceil(count);
end
