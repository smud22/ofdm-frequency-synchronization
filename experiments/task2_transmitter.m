function [fig, tx, bits, frame] = task2_transmitter(cfg, runId, k)
% Формирование кадра и показ опорных символов во времени и по поднесущим

% Входные аргументы
% k — номер кадра от нуля, по умолчанию 0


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
frame = lls.schedule.frame(model.timing, k);
sources = lls.ofdm.makeSources(wave, runId);
[tx, bits, bins] = lls.ofdm.transmit(frame, wave, sources);

L = model.timing.symbolSamples;
pair = tx(1:2*L);
n = 0:2*L-1;
fig = figure(Name='Задача 2. OFDM-передатчик', Color='white', Position=[100 100 1040 720]);
theme(fig, 'light');
layout = tiledlayout(fig, 2, 1, 'TileSpacing', 'compact', 'Padding', 'compact');
title(layout, 'OFDM-кадр с двумя одинаковыми опорами', 'FontSize', 16);
info = 'ID Прогона: %d';
subtitle(layout, sprintf(info, runId));

ax = nexttile(layout);
plot(ax, n, real(pair), 'Color', '#2064A2', 'LineWidth', 1.3);
hold(ax, 'on');
plot(ax, n, imag(pair), 'Color', '#008375', 'LineWidth', 1.1);
if wave.cpLength > 0
    xregion(ax, [0 L], [0 L] + wave.cpLength, 'FaceColor', '#E69728', 'FaceAlpha', 0.25);
end
xline(ax, L, '--', 'Color', '#474747', 'LineWidth', 1.2);
hold(ax, 'off');
xlim(ax, [0 2*L]);
xticks(ax, unique([0 wave.cpLength floor(L/2) L L+wave.cpLength L+floor(L/2) 2*L]));
ylabel(ax, 'Амплитуда');
xlabel(ax, 'Номер отсчёта от начала кадра');
title(ax, sprintf('Опорная пара во времени'));
if wave.cpLength > 0
    legend(ax, 'I', 'Q', 'Циклический префикс', 'Location', 'northoutside', 'Orientation', 'horizontal');
else
    legend(ax, 'I', 'Q', 'Location', 'northoutside', 'Orientation', 'horizontal');
end

axGrid = nexttile(layout);
carriers = -floor(wave.fftSize/2):ceil(wave.fftSize/2)-1;
amplitudes = abs(fftshift(bins(:, 1)));
stem(axGrid, carriers, amplitudes, 'filled', 'Color', '#2064A2', 'MarkerSize', 3);
xlim(axGrid, [carriers(1)-1 carriers(end)+1]);
ylim(axGrid, [-0.06 1.18]);
yticks(axGrid, [0 0.5 1]);
xticks(axGrid, unique([carriers(1) min(wave.active) 0 max(wave.active) carriers(end)]));
xlabel(axGrid, 'Номер поднесущей относительно центра полосы');
ylabel(axGrid, 'Модуль X[k]');
title(axGrid, sprintf('Первая опора на входе IFFT'));

for axisHandle = [ax axGrid]
    grid(axisHandle, 'on');
    axisHandle.Box = 'off';
    axisHandle.FontSize = 11;
end
end
