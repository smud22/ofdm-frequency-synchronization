function [fig, motion] = task1_geometry(cfg)
% Построение графиков координаты поезда и расстояния до БС за проход

% motion — данные из lls.physics.trajectory
%  timeS — время от начала прохода, с
%  xM — координата поезда вдоль пути, м
%  rangeM — расстояние от поезда до БС, м

if nargin == 0
    cfg = lls.config.baseline();
end
model = lls.config.validate(cfg);
T = model.timing.durationS;
tBS = model.timing.traverseS;

timeS = linspace(0, T, 2001);
hasTraverse = tBS >= 0 && tBS <= T;
if hasTraverse
    timeS = unique([timeS, tBS]);
end
motion = lls.physics.trajectory(model, timeS);

fig = figure(Name='Задача 1. Геометрия прохода', Color='white', Position=[100 100 960 640]);
theme(fig, 'light');
layout = tiledlayout(fig, 2, 1, 'TileSpacing', 'compact', 'Padding', 'compact');
title(layout, 'Движение поезда относительно базовой станции', 'FontSize', 16);
scenario = 'Скорость %g км/ч     ·     БС (%g, %g) м     ·     Время прохода %.4g с';
subtitle(layout, sprintf(scenario, cfg.track.speedKmh, cfg.site.xM, cfg.site.yM, T));

axX = nexttile(layout);
plot(axX, motion.timeS, motion.xM, 'LineWidth', 2, 'Color', '#2064A2');
ylabel(axX, 'Координата x, м');
axR = nexttile(layout);
plot(axR, motion.timeS, motion.rangeM, 'LineWidth', 2, 'Color', '#00776D');
ylabel(axR, 'Дальность до БС, м');
xlabel(axR, 'Время от начала прохода, с');
ylim(axR, [0 1.1 * max(motion.rangeM)]);

for ax = [axX axR]
    xlim(ax, [0 T]);
    xticks(ax, linspace(0, T, 9));
    grid(ax, 'on');
    ax.FontSize = 12;
    ax.Box = 'off';
    if hasTraverse
        xline(ax, tBS, '--', 'Color', '#A65222', 'LineWidth', 1.2);
    end
end
if hasTraverse
    labelPoint(axX, tBS, cfg.site.xM, sprintf('Траверз, %.4g с', tBS), -0.07);
    labelPoint(axR, tBS, abs(cfg.site.yM), sprintf('Минимум %g м', abs(cfg.site.yM)), 0.32);
end
end

function labelPoint(ax, t, value, caption, dy)
hold(ax, 'on');
plot(ax, t, value, 'o', MarkerFaceColor='#A65222', MarkerEdgeColor='white', MarkerSize=9);
offset = 0.02 * diff(ax.XLim);
align = 'left';
if t > mean(ax.XLim)
    offset = -offset;
    align = 'right';
end
labelY = value + dy * diff(ax.YLim);
label = text(ax, t + offset, labelY, caption, HorizontalAlignment=align, VerticalAlignment='middle');
label.Color = '#854019';
label.FontSize = 12;
label.BackgroundColor = 'white';
label.Margin = 2;
hold(ax, 'off');
end
