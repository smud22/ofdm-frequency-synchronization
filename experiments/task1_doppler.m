function [fig, data] = task1_doppler(cfg)
% Сравнение истинного Доплера и расчёта приёмника при точной навигации

% data — результаты расчёта в точках графиков
%  timeS — время от начала прохода, с
%  dopplerHz — истинный доплеровский сдвиг, Гц
%  geoHz — сдвиг по данным приёмника, Гц
%  dopplerRateHzPerS — скорость изменения истинного сдвига, Гц/с
%  maxDifferenceHz — наибольшая по модулю разность двух сдвигов, Гц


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

truth = lls.physics.evaluate(model, timeS);
obs = lls.nav.observe(truth);
data.timeS = truth.timeS;
data.dopplerHz = truth.dopplerHz;
data.geoHz = lls.physics.doppler(model.site, obs, model.wave.fcHz);
data.dopplerRateHzPerS = truth.dopplerRateHzPerS;
data.maxDifferenceHz = max(abs(data.dopplerHz - data.geoHz));

fig = figure(Name='Задача 1. Доплеровский сдвиг', Position=[100 100 980 700], Color='white');
theme(fig, 'light');
layout = tiledlayout(fig, 2, 1, 'TileSpacing', 'compact', 'Padding', 'compact');
title(layout, 'Доплеровский сдвиг при проходе поезда', 'FontSize', 16);
scenario = 'Скорость %g км/ч     ·     БС (%g, %g) м     ·     Несущая %g ГГц';
subtitle(layout, sprintf(scenario, cfg.track.speedKmh, cfg.site.xM, cfg.site.yM, cfg.wave.fcHz / 1e9));

axF = nexttile(layout);
plot(axF, data.timeS, data.dopplerHz, 'Color', '#2064A2', 'LineWidth', 2);
hold(axF, 'on');
idx = unique([1:100:numel(timeS), numel(timeS), find(timeS == tBS)]);
points = plot(axF, data.timeS(idx), data.geoHz(idx), 'o', MarkerSize=5);
points.MarkerEdgeColor = '#A65222';
points.MarkerFaceColor = 'white';
labels = {'Истинный сдвиг', 'По данным приёмника'};
legend(axF, labels, Location='northeast', AutoUpdate='off', Box='off');
ylabel(axF, 'Сдвиг, Гц');
yline(axF, 0, 'Color', '#A1ACB7');
limitHz = max(1, 1.15 * max(abs(data.dopplerHz)));
ylim(axF, [-limitHz limitHz]);

axRate = nexttile(layout);
plot(axRate, data.timeS, data.dopplerRateHzPerS, 'Color', '#00776D', 'LineWidth', 2);
ylabel(axRate, 'Изменение сдвига, Гц/с');
xlabel(axRate, 'Время от начала прохода, с');
[peak, iPeak] = max(abs(data.dopplerRateHzPerS));
ylim(axRate, [-1.12 0.1] * max(1, peak));
hold(axRate, 'on');
peakTime = data.timeS(iPeak);
peakRate = data.dopplerRateHzPerS(iPeak);
plot(axRate, peakTime, peakRate, 'o', MarkerSize=8, MarkerEdgeColor='white', MarkerFaceColor='#A65222');
caption = sprintf('Быстрее всего сдвиг меняется при t = %.4g с  (%.2f Гц/с)', peakTime, peakRate);
title(axRate, caption, FontSize=12);

for ax = [axF axRate]
    xlim(ax, [0 T]);
    xticks(ax, linspace(0, T, 9));
    grid(ax, 'on');
    ax.FontSize = 12;
    ax.Box = 'off';
    if hasTraverse
        xline(ax, tBS, '--', 'Color', '#A65222', 'LineWidth', 1.1);
    end
end
end
