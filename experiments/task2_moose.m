function [fig, result] = task2_moose(cfg, runId, k)
% Сравнение одиночных оценок Moose для одной опорной пары при разных SNR

% Входные аргументы
% cfg — параметры сценария, по умолчанию lls.config.baseline()
%  channel.snrDb — SNR для показа отдельных произведений, дБ
% runId — номер прогона от 1, по умолчанию 1
% k — номер кадра от нуля, по умолчанию 0

% Выходные аргументы
% fig — графики фаз отдельных произведений и оценки частоты по всей паре
% result — диагностические величины для одной опорной пары
%  frame — разметка кадра из lls.schedule.frame
%  intervalS — расстояние во времени между соответствующими отсчётами, с
%  limitHz — граница однозначного оценивания по модулю, Гц
%  centerTimeS — середина интервала от первого до последнего полезного отсчёта пары, с
%  availableTimeS — время границы сразу после двух опор от начала прохода, с
%  trueHz — истинный CFO в середине измерительного интервала, Гц
%  estimateHz — оценка при заданном в конфигурации SNR, Гц
%  correlation — комплексная сумма произведений при этом SNR
%  products — столбец слагаемых корреляции при этом SNR
%  stats — таблица SNR, угла корреляции, оценки и ошибки относительно trueHz

if nargin < 1
    cfg = lls.config.baseline();
end
if nargin < 2
    runId = 1;
end
if nargin < 3
    k = 0;
end

model = lls.scenario.makeRun(cfg, runId);
wave = model.wave;
fsHz = model.timing.fsHz;
L = model.timing.symbolSamples;
frame = lls.schedule.frame(model.timing, k);
sources = lls.ofdm.makeSources(wave, runId);
tx = lls.ofdm.transmit(frame, wave, sources);
[rx, truth, ~, power] = lls.channel.propagate(tx, frame, model);

% Приёмник получает только пару до первого информационного символа
idx = 1:2*L;
[freqHz, z, products] = lls.rx.moose(rx(idx), wave, fsHz);
result.frame = frame;
result.intervalS = L / fsHz;
result.limitHz = 1 / (2 * result.intervalS);
result.estimateHz = freqHz;
result.correlation = z;
result.products = products;

% Середина измерительного интервала нужна только для сопоставления с физической моделью
center = frame.firstSample + (wave.cpLength + 2*L - 1) / 2;
result.centerTimeS = center / fsHz;
result.availableTimeS = frame.firstDataSample / fsHz;
reference = lls.physics.evaluate(model, result.centerTimeS);
result.trueHz = reference.cfoHz;

% При всех SNR сохраняем отсчёты сигнала и одну реализацию нормированного шума
clean = lls.channel.apply(tx(idx), truth.phaseRad(idx), 0);
snrDb = unique([0:5:30 cfg.channel.snrDb Inf]).';
estimateHz = zeros(size(snrDb));
angleDeg = zeros(size(snrDb));
for i = 1:numel(snrDb)
    if snrDb(i) == cfg.channel.snrDb
        estimateHz(i) = freqHz;
        angleDeg(i) = rad2deg(angle(z));
    else
        noise = lls.channel.generateNoise(frame.numSamples, power.tx, snrDb(i), runId, k);
        [estimateHz(i), zi] = lls.rx.moose(clean + noise(idx), wave, fsHz);
        angleDeg(i) = rad2deg(angle(zi));
    end
end
errorHz = estimateHz - result.trueHz;
result.stats = table(snrDb, angleDeg, estimateHz, errorHz);

fig = figure(Name='Задача 2. Оценивание Moose', Color='white', Position=[100 80 1000 740]);
theme(fig, 'light');
layout = tiledlayout(fig, 2, 1, 'TileSpacing', 'compact', 'Padding', 'compact');
title(layout, 'Оценка CFO по двум опорным символам', 'FontSize', 16);
info = 'ID прогона:  %d    ·    Истинный CFO %+.3f Гц';
subtitle(layout, sprintf(info, runId, result.trueHz));

axPhase = nexttile(layout);
n = 1:wave.fftSize;
plot(axPhase, n, rad2deg(angle(products)), '.', 'Color', '#2064A2', 'MarkerSize', 13);
hold(axPhase, 'on');
phaseDeg = rad2deg(angle(z));
yline(axPhase, phaseDeg, 'Color', '#BD4B17', 'LineWidth', 1.8);
hold(axPhase, 'off');
xlim(axPhase, [0 wave.fftSize+1]);
ylim(axPhase, [-185 185]);
yticks(axPhase, -180:60:180);
xlabel(axPhase, 'Номер соответствующей пары полезных отсчётов');
ylabel(axPhase, 'Угол, градусы');
title(axPhase, sprintf('SNR %g дБ    ·    Угол суммы %+.3f°    ·    Оценка %+.2f Гц', cfg.channel.snrDb, phaseDeg, freqHz));
legend(axPhase, 'Угол отдельного произведения', 'Угол комплексной суммы', 'Location', 'northwest');

axFreq = nexttile(layout);
finiteSnr = isfinite(snrDb);
plot(axFreq, snrDb(finiteSnr), estimateHz(finiteSnr), '-o', 'Color', '#2064A2', 'LineWidth', 1.6, 'MarkerFaceColor', '#2064A2');
hold(axFreq, 'on');
yline(axFreq, result.trueHz, '--', 'Color', '#00776D', 'LineWidth', 1.8);
hold(axFreq, 'off');
xticks(axFreq, snrDb(finiteSnr));
xlim(axFreq, [min(snrDb)-1 max(snrDb(finiteSnr))+1]);
xlabel(axFreq, 'SNR, дБ');
ylabel(axFreq, 'Частота, Гц');
title(axFreq, sprintf('Одна и та же пара при разных SNR    ·    Оценка без шума %+.3f Гц', estimateHz(end)));
legend(axFreq, 'Оценка Moose', 'CFO в середине интервала', 'Location', 'best');
for ax = [axPhase axFreq]
    grid(ax, 'on');
    ax.Box = 'off';
    ax.FontSize = 11;
end
end
