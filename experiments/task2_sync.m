function [fig, result] = task2_sync(cfg, runId, W, numFrames)
% Сравнение одиночных и сглаженных оценок CFO и фазовой ошибки между обновлениями

% Входные аргументы
% cfg — параметры сценария, по умолчанию lls.config.baseline()
% runId — номер прогона от 1, по умолчанию 1
% W — длина окна в оценках, по умолчанию 8 для иллюстрации
% numFrames — число последовательных кадров от начала прохода, по умолчанию до 64

% Выходные аргументы
% fig — графики частоты и остаточной фазы после коррекции
% result — диагностические результаты одного фрагмента прохода
%  frames — таблица частот на границе данных, заполнения окна и фаз в радианах
%  stats — число битов, ошибок и BER для трёх способов обработки
%  state — состояние выбранного окна после последнего кадра

if nargin < 1
    cfg = lls.config.baseline();
end
if nargin < 2
    runId = 1;
end
if nargin < 3
    W = 8;
end
model = lls.scenario.makeRun(cfg, runId);
if nargin < 4
    numFrames = min(64, model.timing.numFrames);
end
if numFrames < 1 || numFrames > model.timing.numFrames || mod(numFrames, 1) ~= 0
    error('Выберите целое число кадров в пределах прохода.');
end

wave = model.wave;
fsHz = model.timing.fsHz;
L = model.timing.symbolSamples;
sources = lls.ofdm.makeSources(wave, runId);
referencePair = sources.referencePair;
states = {lls.rx.initSync(fsHz, 1), lls.rx.initSync(fsHz, W)};
k = (0:numFrames-1).';
timeS = zeros(numFrames, 1);
trueHz = nan(numFrames, 1);
rawHz = nan(numFrames, 1);
smoothHz = zeros(numFrames, 1);
count = zeros(numFrames, 1);
phaseRad = zeros(numFrames, 1);
estimateRad = nan(numFrames, 1);
offsetRad = zeros(numFrames, 1);
numErrors = zeros(3, 1);
totalBits = 0;
shown = min(10, numFrames);
traceTime = cell(shown, 1);
traceError = cell(shown, 2);

for i = 1:numFrames
    frame = lls.schedule.frame(model.timing, k(i));
    [tx, bits] = lls.ofdm.transmit(frame, wave, sources);
    [rx, truth] = lls.channel.propagate(tx, frame, model);
    rawHz(i) = lls.rx.moose(rx(1:2*L), wave, fsHz);
    timeS(i) = frame.firstDataSample / fsHz;
    first = frame.firstDataSample - frame.firstSample + 1;
    if frame.numDataSymbols > 0
        trueHz(i) = truth.cfoHz(first);
    end

    totalBits = totalBits + numel(bits);
    before = lls.ofdm.receive(rx, frame, wave);
    numErrors(1) = numErrors(1) + nnz(before ~= bits);
    for j = 1:2
        [corrected, state, info] = lls.rx.synchronize(rx, frame, referencePair, rawHz(i), states{j});
        states{j} = state;
        after = lls.ofdm.receive(corrected, frame, wave);
        numErrors(j+1) = numErrors(j+1) + nnz(after ~= bits);

        % Остаток в начале приводим к +-π и сохраняем все последующие обороты внутри кадра
        if i <= shown && frame.numDataSymbols > 0
            idx = [first:L:frame.numSamples frame.numSamples].';
            elapsed = (idx - first) / fsHz;
            startError = truth.phaseRad(first) - info.phaseRad - state.offsetRad;
            change = truth.phaseRad(idx) - truth.phaseRad(first) - 2*pi*state.freqHz * elapsed;
            traceTime{i} = [truth.timeS(idx); NaN];
            traceError{i, j} = [angle(exp(1j*startError)) + change; NaN];
        end
    end
    smoothHz(i) = state.freqHz;
    count(i) = info.count;
    phaseRad(i) = info.phaseRad;
    estimateRad(i) = info.estimateRad;
    offsetRad(i) = state.offsetRad;
end

result.frames = table(k, timeS, trueHz, rawHz, smoothHz, count, phaseRad, estimateRad, offsetRad);
mode = ["Без коррекции"; "W = 1"; "W = " + string(W)];
numBits = repmat(totalBits, 3, 1);
ber = numErrors ./ numBits;
result.stats = table(mode, numBits, numErrors, ber);
result.state = states{2};

fig = figure(Name='Задача 2. Синхронизация по сигналу', Color='white', Position=[100 80 1050 740]);
theme(fig, 'light');
layout = tiledlayout(fig, 2, 1, 'TileSpacing', 'compact', 'Padding', 'compact');
title(layout, 'Частотная и фазовая синхронизация по опорным парам', 'FontSize', 16);
caption = 'ID прогона: %d  ·  SNR %g дБ';
subtitle(layout, sprintf(caption, runId, cfg.channel.snrDb));
if totalBits == 0
    subtitle(layout, 'В выбранных кадрах нет информационных символов');
    return
end

ax = nexttile(layout);
plot(ax, k, rawHz, '.-', 'Color', '#739BC2', 'MarkerSize', 11);
hold(ax, 'on');
plot(ax, k, smoothHz, 'o-', 'Color', '#006E64', 'LineWidth', 1.6, 'MarkerSize', 4);
plot(ax, k, trueHz, '--', 'Color', '#303744', 'LineWidth', 1.4);
hold(ax, 'off');
xlim(ax, [-0.5 numFrames-0.5]);
ylabel(ax, 'Частота, Гц');
xlabel(ax, 'Номер кадра');
title(ax, 'Оценка частоты к началу данных');
legend(ax, 'Moose', sprintf('Среднее при W = %d', W), 'Истинный CFO', 'Location', 'best');

axPhase = nexttile(layout);
tMs = 1000 * vertcat(traceTime{:});
plot(axPhase, tMs, rad2deg(vertcat(traceError{:, 1})), 'Color', '#739BC2', 'LineWidth', 1.6);
hold(axPhase, 'on');
plot(axPhase, tMs, rad2deg(vertcat(traceError{:, 2})), 'Color', '#006E64', 'LineWidth', 2);
yline(axPhase, 0, 'Color', '#303744');
hold(axPhase, 'off');
xlim(axPhase, [0 max(tMs, [], 'omitnan')]);
ylabel(axPhase, 'Остаточная фаза, градусы');
xlabel(axPhase, 'Время от начала прохода, мс');
title(axPhase, 'Накопление ошибки фазы между опорными парами');
legend(axPhase, 'W = 1', sprintf('W = %d', W), 'Location', 'best');
for a = [ax axPhase]
    grid(a, 'on');
    a.Box = 'off';
    a.FontSize = 11;
end
end
