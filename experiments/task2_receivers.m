function [fig, result] = task2_receivers(cfg, runId, W1, W3, numFrames)
% Входные аргументы
% cfg — параметры сценария, по умолчанию lls.config.baseline()
% runId — номер прогона от 1, по умолчанию 1
% W1 — длина окна Rx1 в оценках полного CFO, по умолчанию 8
% W3 — длина окна Rx3 в оценках остатка, по умолчанию 8
% numFrames — число кадров на участок от 1, по умолчанию до 64

% Выходные аргументы
% result — диагностические результаты одного прогона
%  frames — частоты на границе данных, число битов и ошибок по кадрам и режимам
%  stats — счётчики и BER на выбранных участках по каждому приёмнику
%  states — состояния Rx1, Rx2 и Rx3 к концу обработанного фрагмента
%  specs — параметры режимов из lls.rx.specs

if nargin < 1
    cfg = lls.config.baseline();
end
if nargin < 2
    runId = 1;
end
if nargin < 3
    W1 = 8;
end
if nargin < 4
    W3 = 8;
end
model = lls.scenario.makeRun(cfg, runId);
timing = model.timing;
if nargin < 5
    numFrames = min(64, timing.numFrames);
end
if numFrames < 1 || numFrames > timing.numFrames || mod(numFrames, 1) ~= 0
    error('Выберите целое число кадров на участок в пределах прохода.');
end

% Выбираем участки по номерам кадров, но не пропускаем сигнал между ними
starts = 0;
labels = "Начало пути";
if timing.traverseS >= 0 && timing.traverseS < timing.durationS
    center = round(timing.traverseS * timing.fsHz / timing.frameSamples);
    near = min(center - floor(numFrames/2), timing.numFrames - numFrames);
    if near > 0
        starts(2) = near;
        labels(2) = "Около траверза";
    end
end
last = starts(end) + numFrames - 1;
specs = lls.rx.specs(model.wave, model.site, timing.fsHz, W1, W3);
states = cell(1, 3);
sources = lls.ofdm.makeSources(model.wave, runId);
input.referencePair = sources.referencePair;
names = ["Rx1"; "Rx2"; "Rx3"];

% Три соседние строки таблицы относятся к одной и той же реализации канала
k = repelem((0:last).', 3);
receiver = repmat(names, last+1, 1);
timeS = nan(size(k));
xM = nan(size(k));
trueHz = nan(size(k));
geoHz = nan(size(k));
rawHz = nan(size(k));
signalHz = nan(size(k));
estimateHz = nan(size(k));
numBits = zeros(size(k));
numErrors = zeros(size(k));
for index = 0:last
    frame = lls.schedule.frame(timing, index);
    [tx, bits] = lls.ofdm.transmit(frame, model.wave, sources);
    [rx, truth] = lls.channel.propagate(tx, frame, model);
    input.frame = frame;
    input.rx = rx;
    input.obs = lls.nav.observe(truth);
    first = frame.firstDataSample - frame.firstSample + 1;
    for j = 1:3
        [out, states{j}] = lls.rx.step(input, specs(j), states{j});
        row = 3*index + j;
        rawHz(row) = out.rawHz;
        signalHz(row) = out.signalHz;
        numBits(row) = numel(bits);
        numErrors(row) = nnz(out.bits ~= bits);
        if frame.numDataSymbols > 0
            timeS(row) = truth.timeS(first);
            xM(row) = truth.xM(first);
            trueHz(row) = truth.cfoHz(first);
            geoHz(row) = out.geoHz(first);
            estimateHz(row) = out.cfoHz(first);
        end
    end
end
residualHz = trueHz - estimateHz;
result.frames = table(k, receiver, timeS, xM, trueHz, geoHz, rawHz, signalHz, estimateHz, residualHz, numBits, numErrors);
result.states = states;
result.specs = specs;

fig = figure(Name='Задача 2. Три приёмника', Color='white', Position=[100 80 1060 740]);
theme(fig, 'light');
layout = tiledlayout(fig, numel(starts), 1, 'TileSpacing', 'compact', 'Padding', 'compact');
title(layout, 'Остаточный CFO в начале данных каждого кадра', 'FontSize', 16);
caption = 'ID прогона %d    ·    SNR %g дБ    ·    Rx1  W = %d    ·    Rx3  W = %d';
subtitle(layout, sprintf(caption, runId, cfg.channel.snrDb, W1, W3));
sections = cell(numel(starts), 1);
for s = 1:numel(starts)
    ids = starts(s) + (0:numFrames-1);
    rows = (1:3).' + 3*ids;
    section = repmat(labels(s), 3, 1);
    firstFrame = repmat(ids(1), 3, 1);
    lastFrame = repmat(ids(end), 3, 1);
    W = [specs.W].';
    bitsTotal = sum(reshape(numBits(rows), 3, []), 2);
    errors = sum(reshape(numErrors(rows), 3, []), 2);
    ber = errors ./ bitsTotal;
    sections{s} = table(section, names, W, firstFrame, lastFrame, bitsTotal, errors, ber);

    ax = nexttile(layout);
    hold(ax, 'on');
    plot(ax, ids, residualHz(rows(1,:)), 'o', 'Color', '#2064A2', 'MarkerSize', 6, 'LineWidth', 1.2);
    plot(ax, ids, residualHz(rows(2,:)), '--', 'Color', '#BA4A17', 'LineWidth', 1.8);
    plot(ax, ids, residualHz(rows(3,:)), '.-', 'Color', '#00776D', 'LineWidth', 1.4, 'MarkerSize', 9);
    hold(ax, 'off');
    xlim(ax, [ids(1)-0.5 ids(end)+0.5]);
    ylabel(ax, 'Остаточный CFO, Гц');
    xlabel(ax, 'Номер кадра');
    title(ax, labels(s));
    grid(ax, 'on');
    ax.Box = 'off';
    ax.FontSize = 11;
end
result.stats = vertcat(sections{:});
key = legend(ax, 'Rx1 · Moose', 'Rx2 · Геометрия', 'Rx3 · Геометрия и Moose', 'Orientation', 'horizontal');
key.Layout.Tile = 'south';
end
