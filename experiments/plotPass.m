function [fig, detail] = plotPass(result)
% Построение графиков по сохранённым данным

% Входные аргументы
% result — результат lls.runPass с параметрами модели и рядами по символам

% Выходные аргументы
% fig — профили MSE, смещения и BER на участках длиной 10 м
% detail — частота на всём проходе и на интервале нескольких кадров у траверза

model = result.model;
s = result.series;
if isempty(s.timeS)
    error('В проходе нет информационных символов для построения графиков.');
end
colors = [0.11 0.36 0.66; 0.78 0.30 0.08; 0.00 0.47 0.39];
names = {'Rx1 · Moose', 'Rx2 · Геометрия', 'Rx3 · Геометрия и Moose'};
info = 'ID прогона: %d    ·    SNR %g дБ    ·    W1 = %d    ·    W3 = %d';
params = sprintf(info, model.runId, model.channel.snrDb, result.specs(1).W, result.specs(3).W);

% Группировка по координате нужна только для графика
[~, ~, group] = unique(floor(s.xM / 10));
x = accumarray(group, s.xM, [], @mean);
bias = zeros(numel(x), 3);
mse = zeros(numel(x), 3);
ber = zeros(numel(x), 3);
for j = 1:3
    e = s.residualHz(:, j);
    bias(:, j) = accumarray(group, -e, [], @mean);
    mse(:, j) = accumarray(group, e.^2, [], @mean);
    ber(:, j) = 100 * accumarray(group, s.bitErrors(:, j), [], @mean) / model.wave.bitsPerSymbol;
end

fig = figure(Name='Задача 2. Метрики прохода', Color='white', Position=[100 50 1100 870]);
theme(fig, 'light');
layout = tiledlayout(fig, 3, 1, 'TileSpacing', 'compact', 'Padding', 'compact');
title(layout, 'Синхронизация на всём пути', 'FontSize', 16);
subtitle(layout, params);
values = {mse, bias, ber};
units = {'MSE, Гц²', 'Смещение, Гц', 'BER, %'};
for m = 1:3
    ax = nexttile(layout);
    lines = plot(ax, x, values{m}, 'LineWidth', 1.4);
    colororder(ax, colors);
    if m == 1 && all(mse > 0, 'all')
        ax.YScale = 'log';
    end
    xlim(ax, [model.track.xStartM model.track.xEndM]);
    xline(ax, [-50 50], '--', 'Color', '#586471');
    ylabel(ax, units{m});
    grid(ax, 'on');
    ax.Box = 'off';
    ax.FontSize = 11;
    ax.Toolbar.Visible = 'off';
end
xlabel(ax, 'Координата поезда x, м');
key = legend(lines, names, 'Orientation', 'horizontal');
key.Layout.Tile = 'south';

detail = figure(Name='Задача 2. Частота за проход', Color='white', Position=[100 60 1100 760]);
theme(detail, 'light');
layout = tiledlayout(detail, 2, 1, 'TileSpacing', 'compact', 'Padding', 'compact');
title(layout, 'Истинный и оценённый CFO на информационных символах', 'FontSize', 16);
subtitle(layout, params);
axFull = nexttile(layout);
% На длинном интервале показываем начало данных каждого кадра
first = [true; diff(s.frameIndex) ~= 0];
frequencies = [s.estimateHz s.trueHz];
lines = plot(axFull, s.timeS(first), frequencies(first, :), 'LineWidth', 1.3);
colororder(axFull, [colors; 0.12 0.13 0.17]);
lines(4).LineStyle = '--';
title(axFull, 'Начало данных каждого кадра');
xlim(axFull, [0 model.timing.durationS]);
xlabel(axFull, 'Время от начала прохода, с');

axZoom = nexttile(layout);
[~, nearest] = min(abs(s.xM - model.site.xM));
selected = abs(s.frameIndex - s.frameIndex(nearest)) <= 4;
t = s.timeS(selected);
hz = frequencies(selected, :);
pos = (1:numel(t)).' + cumsum([false; diff(s.frameIndex(selected)) ~= 0]);
timeMs = nan(pos(end), 1);
trace = nan(pos(end), 4);
timeMs(pos) = 1000 * (t - model.timing.traverseS);
trace(pos, :) = hz;
lines = plot(axZoom, timeMs, trace, 'LineWidth', 1.8);
colororder(axZoom, [colors; 0.12 0.13 0.17]);
lines(4).LineStyle = '--';
title(axZoom, 'Каждый символ данных в ближайших к траверзу кадрах');
xlabel(axZoom, 'Время относительно траверза, мс');
for ax = [axFull axZoom]
    grid(ax, 'on');
    ax.Box = 'off';
    ax.FontSize = 11;
    ax.Toolbar.Visible = 'off';
    ylabel(ax, 'Частота, Гц');
end
key = legend(lines, [names {'Истинный CFO'}], 'Orientation', 'horizontal');
key.Layout.Tile = 'south';
end
