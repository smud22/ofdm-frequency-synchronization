function fig = plotWindows(series)
% Построение зависимостей MSE от длины окна с выделением минимумов по проходу

% Входные аргументы
% series — результат сценария task2_windows
%  cfg — параметры скорости, положения БС и периода опор
%  curves — таблица средних по прогонам из lls.metrics.selectWindows

% Выходные аргументы
% fig — графики для Rx1 и Rx3 в едином масштабе

cfg = series.cfg;
c = series.curves;
snr = unique(c.snrDb);
windows = unique(c.W);
titles = ["Rx1  ·  Полный CFO по Moose", "Rx3  ·  Геометрия и Moose"];
modes = ["Rx1" "Rx3"];
palette = [0.61 0.13 0.17; 0.84 0.35 0.09; 0.65 0.49 0.00; 0.02 0.46 0.35];
palette = [palette; 0.04 0.52 0.68; 0.11 0.30 0.68; 0.44 0.20 0.62];
colors = interp1(1:7, palette, linspace(1, 7, numel(snr)));
fig = figure(Name='Задача 2. Выбор окон', Color='white', Position=[100 80 1140 640]);
theme(fig, 'light');
layout = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
title(layout, 'Средний квадрат ошибки CFO за весь проход', 'FontSize', 17);
info = 'Проходов на точку: %d   ·    Ромб - минимум для каждого SNR';
subtitle(layout, sprintf(info, c.numRuns(1)));
labels = compose('%g дБ', snr);
handles = gobjects(numel(snr), 1);
for j = 1:2
    ax = nexttile(layout);
    hold(ax, 'on');
    ax.FontSize = 11;
    ax.Toolbar.Visible = 'off';
    if all(c.mseHz2 > 0)
        ax.YScale = 'log';
    end
    for i = 1:numel(snr)
        part = c(c.receiver == modes(j) & c.snrDb == snr(i), :);
        col = colors(i,:);
        width = 1.6 + 0.8 * (snr(i) == cfg.channel.snrDb);
        handles(i) = plot(ax, part.W, part.mseHz2, '-o', 'Color', col, 'LineWidth', width, 'MarkerSize', 4);
        plot(ax, part.W(part.selected), part.mseHz2(part.selected), 'd', 'Color', col, 'MarkerFaceColor', col, 'MarkerSize', 10);
    end
    ax.XScale = 'log';
    xticks(ax, windows);
    xticklabels(ax, string(windows));
    xlim(ax, [0.83*min(windows) 1.2*max(windows)]);
    if all(c.mseHz2 > 0)
        ylim(ax, [min(c.mseHz2)/1.6 max(c.mseHz2)*1.6]);
    end
    ax.XMinorTick = 'off';
    ax.XMinorGrid = 'off';
    ax.YMinorGrid = 'off';
    ax.XGrid = 'on';
    ax.YGrid = 'on';
    title(ax, titles(j), 'FontSize', 13);
    xlabel(ax, 'Длина окна W');
    ylabel(ax, 'MSE, Гц²');
end
key = legend(handles, labels, 'Orientation', 'horizontal', 'Box', 'off');
key.Layout.Tile = 'south';
title(key, 'SNR');
end
