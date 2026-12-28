function [stats, raw] = windowPass(cfg, runId, snrGrid, windows)
% Расчёт MSE и смещения для всех окон и уровней SNR на одном проходе с точной навигацией

% Входные аргументы
% cfg — параметры сценария в формате lls.config.baseline()
% runId — номер независимого прогона от 1
% snrGrid — вектор значений SNR в дБ вместо cfg.channel.snrDb
% windows — вектор длин причинного окна в оценках Moose

% Выходные аргументы
% stats — таблица по сочетаниям SNR, окна и режима, без демодуляции битов
%  runId, snrDb, receiver, W — номер прогона, SNR в дБ, приёмник и число оценок
%  numSymbols, numNear, numFar — числа символов по проходу и зонам
%  mseHz2, nearHz2, farHz2 — MSE по проходу, при |x| ≤ 50 м и при |x| > 50 м, Гц²
%  biasHz — смещение оценки за весь проход, Гц
% raw — данные для повторного усреднения без моделирования канала
%  rx1Hz, rx3Hz — оценки Moose в Гц, строки по кадрам, столбцы по SNR
%  txPower — столбец средних мощностей полных переданных кадров с опорами и CP
%  offsetHz, driftHzPerS — параметры генераторов, Гц и Гц/с

model = lls.scenario.makeRun(cfg, runId);
if model.timing.numSymbols < 3
    error('Для подбора окна нужен хотя бы один информационный символ.');
end
[frameRow, trueHz, geoHz, near] = symbolGrid(model);
raw = measurePairs(model, snrGrid);
raw.offsetHz = model.osc.offsetHz;
raw.driftHzPerS = model.osc.driftHzPerS;

% Во всех вариантах одна и та же нумерация символов и кадров
[W, snrIndex, mode] = ndgrid(windows, 1:numel(snrGrid), 1:2);
W = W(:);
mode = mode(:);
snrIndex = snrIndex(:);
snrDb = reshape(snrGrid(snrIndex), [], 1);
names = ["Rx1"; "Rx3"];
receiver = names(mode);
numSymbols = repmat(numel(trueHz), size(W));
numNear = repmat(nnz(near), size(W));
numFar = numSymbols - numNear;
runId = repmat(runId, size(W));
mseHz2 = zeros(size(W));
nearHz2 = zeros(size(W));
farHz2 = zeros(size(W));
biasHz = zeros(size(W));
for i = 1:numel(W)
    if mode(i) == 1
        held = lls.rx.windowTrace(raw.rx1Hz(:, snrIndex(i)), W(i));
        residual = trueHz - held(frameRow);
    else
        held = lls.rx.windowTrace(raw.rx3Hz(:, snrIndex(i)), W(i));
        residual = trueHz - (geoHz + held(frameRow));
    end
    squared = residual.^2;
    mseHz2(i) = mean(squared);
    nearHz2(i) = mean(squared(near));
    farHz2(i) = mean(squared(~near));
    biasHz(i) = -mean(residual);
end
stats = table(runId, snrDb, receiver, W, numSymbols, numNear, numFar, mseHz2, nearHz2, farHz2, biasHz);
end

function [frameRow, trueHz, geoHz, near] = symbolGrid(model)
% Построение сетки частот на полных символах данных по фазам на их границах

% Входные аргументы
% model — модель прохода с генераторами из lls.scenario.makeRun

% Выходные аргументы
% frameRow — столбец индексов строк измерений Moose от 1 для каждого символа данных
% trueHz — столбец истинных средних частот, Гц
% geoHz — столбец средних частот геометрической поправки, Гц
% near — логический столбец принадлежности к зоне |x| ≤ 50 м

timing = model.timing;
L = timing.symbolSamples;
P = model.wave.period;
boundaries = (0:timing.numSymbols).' * L / timing.fsHz;
truth = lls.physics.evaluate(model, boundaries);
obs = lls.nav.observe(truth);
r0 = hypot(obs.xM(1) - model.site.xM, obs.yM(1) - model.site.yM);
geo = lls.rx.exactGeometry(model.site, obs, model.wave.fcHz, r0);

% Первые два символа каждого кадра исключаем, в том числе в конце прохода
symbol = (0:timing.numSymbols-1).';
data = mod(symbol, P) >= 2;
frameRow = floor(symbol(data) / P) + 1;
scale = timing.fsHz / (2*pi*L);
full = diff(truth.phaseRad) * scale;
correction = diff(geo.phaseRad) * scale;
trueHz = full(data);
geoHz = correction(data);
motion = lls.physics.trajectory(model, (symbol(data) + 0.5) * L / timing.fsHz);
near = abs(motion.xM) <= 50;
end

function raw = measurePairs(model, snrGrid)
% Измерения Moose на одинаковых парах с общим шумом для всех окон

% Входные аргументы
% model — модель из lls.scenario.makeRun с точными данными движения
% snrGrid — вектор уровней SNR, дБ

% Выходные аргументы
% raw — данные по кадрам в порядке передачи
%  rx1Hz, rx3Hz — оценки по сигналу до и после снятия геометрии, Гц
%  txPower — столбец средних мощностей Tx за каждый кадр

timing = model.timing;
wave = model.wave;
sources = lls.ofdm.makeSources(wave, model.runId);
B = 2 * timing.symbolSamples;
raw.rx1Hz = zeros(timing.numFrames, numel(snrGrid));
raw.rx3Hz = zeros(size(raw.rx1Hz));
raw.txPower = zeros(timing.numFrames, 1);
scale = 10.^(-snrGrid(:).' / 20);
for i = 1:timing.numFrames
    frame = lls.schedule.frame(timing, i-1);
    tx = lls.ofdm.transmit(frame, wave, sources);
    raw.txPower(i) = mean(abs(tx).^2);
    % Philox начинает тот же подпоток, что и при генерации шума полного кадра
    noise = lls.channel.generateNoise(B, raw.txPower(i), 0, model.runId, frame.index);
    truth = lls.physics.at(model, frame.firstSample + (0:B-1).');
    clean = lls.channel.apply(tx(1:B), truth.phaseRad, 0);
    obs = lls.nav.observe(truth);
    if i == 1
        r0 = hypot(obs.xM(1) - model.site.xM, obs.yM(1) - model.site.yM);
    end
    geo = lls.rx.exactGeometry(model.site, obs, wave.fcHz, r0);
    for j = 1:numel(snrGrid)
        pair = clean + noise * scale(j);
        raw.rx1Hz(i, j) = lls.rx.moose(pair, wave, timing.fsHz);
        raw.rx3Hz(i, j) = lls.rx.moose(pair .* geo.rotation, wave, timing.fsHz);
    end
end
end
