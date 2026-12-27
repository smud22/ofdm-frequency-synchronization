function model = validate(cfg)
% Проверка параметров и подготовка модели одного прохода

% Входные аргументы
% cfg — параметры сценария в формате lls.config.baseline()

% Выходные аргументы
% model — копия cfg с рассчитанными полями
%  wave.activeBins — индексы строк IFFT в порядке передачи QPSK-символов
%  wave.bitsPerSymbol — число информационных битов в одном OFDM-символе данных
%  track.speedMps — скорость поезда, м/с
%  track.initialRangeM — дальность до БС при t = 0, м
%  timing.fsHz — частота дискретизации, Гц
%  timing.durationS — длительность прохода, с
%  timing.traverseS — время прохождения поезда напротив БС от начала пути, с
%  timing.numSamples — число отсчётов сигнала за проход
%  timing.symbolSamples — длина OFDM-символа с префиксом, отсчёты
%  timing.frameSamples — длина полного кадра, отсчёты
%  timing.numSymbols — число полных OFDM-символов за проход
%  timing.numFrames — число кадров с целой опорной парой

if cfg.wave.fcHz <= 0 || cfg.wave.spacingHz <= 0 || cfg.wave.fftSize <= 0
    error('Несущая, шаг поднесущих и размер FFT должны быть положительными.');
end
N = cfg.wave.fftSize;
cp = cfg.wave.cpLength;
P = cfg.wave.period;
lengths = [N cp P];
if ~all(isfinite(lengths)) || any(mod(lengths, 1)) || cp < 0 || cp > N || P < 3
    error('Проверьте целые длины FFT, префикса (0…N) и кадра (от 3 символов).');
end
active = cfg.wave.active(:);
outside = active < -floor(N/2) | active >= ceil(N/2);
invalid = outside | active == 0 | mod(active, 1) ~= 0;
if isempty(active) || any(invalid) || numel(unique(active)) ~= numel(active)
    error('Нужны разные ненулевые целые номера поднесущих в пределах сетки FFT.');
end
snrDb = cfg.channel.snrDb;
if ~isscalar(snrDb) || ~isreal(snrDb) || isnan(snrDb) || snrDb == -Inf
    error('Задайте SNR в дБ одним действительным числом или +Inf для канала без шума.');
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
model.wave.activeBins = mod(active, N) + 1;
model.wave.bitsPerSymbol = 2 * numel(active);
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
model.timing.symbolSamples = N + cp;
model.timing.frameSamples = P * model.timing.symbolSamples;
model.timing.numSymbols = floor(model.timing.numSamples / model.timing.symbolSamples);
fullFrames = floor(model.timing.numSymbols / P);
hasLastPair = mod(model.timing.numSymbols, P) >= 2;
model.timing.numFrames = fullFrames + hasLastPair;
end
