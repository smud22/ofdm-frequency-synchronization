function [fig, data, stats] = task1_compensation(cfg, runIds)
% Выходные аргументы
% data — результаты lls.metrics.compareCfo
%  geo — геометрическая поправка из lls.rx.exactGeometry
% stats — таблица результатов, по одной строке на прогон
%  В каждой строке указаны параметры генераторов, пики и среднеквадратичные значения
%  частоты (Гц) и её производной (Гц/с) до и после компенсации

if nargin < 1
    cfg = lls.config.baseline();
end
if nargin < 2
    runIds = 1:20;
end

% Движение и данные навигации одинаковы во всех прогонах серии
base = lls.config.validate(cfg);
T = base.timing.durationS;
tBS = base.timing.traverseS;
timeS = linspace(0, T, 2001);
if tBS >= 0 && tBS <= T
    timeS = unique([timeS, tBS]);
end
motion = lls.physics.trajectory(base, timeS);
obs = lls.nav.observe(motion);
r0 = hypot(obs.xM(1) - cfg.site.xM, obs.yM(1) - cfg.site.yM);
geo = lls.rx.exactGeometry(cfg.site, obs, cfg.wave.fcHz, r0);

for k = 1:numel(runIds)
    model = lls.scenario.makeRun(cfg, runIds(k));
    truth = lls.physics.evaluate(model, timeS);
    result = lls.metrics.compareCfo(truth, geo);
    rows(k) = passStats(model, result);
    if k == 1
        data = result;
        data.geo = geo;
    end
end
stats = struct2table(rows(:));
fig = plotPass(cfg, runIds(1), data, tBS);
end

function row = passStats(model, result)
% Максимумы модулей и среднеквадратичные значения за проход

% row — показатели одного прогона, по одному числу в каждом поле
%  runId — номер прогона
%  offsetHz — начальное рассогласование частот генераторов, Гц
%  driftHzPerS — скорость дрейфа генераторов, Гц/с
%  peakFullHz, peakResidualHz — максимумы модулей полного и остаточного CFO, Гц
%  peakFullRateHzPerS, peakResidualRateHzPerS — максимумы модулей их производных, Гц/с
%  rmsFullHz, rmsResidualHz — среднеквадратичные значения полного и остаточного CFO, Гц
%  rmsFullRateHzPerS, rmsResidualRateHzPerS — среднеквадратичные значения их производных, Гц/с

t = result.timeS;
T = model.timing.durationS;
row.runId = model.runId;
row.offsetHz = model.osc.offsetHz;
row.driftHzPerS = model.osc.driftHzPerS;
row.peakFullHz = max(abs(result.fullHz));
row.peakResidualHz = max(abs(result.residualHz));
row.peakFullRateHzPerS = max(abs(result.fullRateHzPerS));
row.peakResidualRateHzPerS = max(abs(result.residualRateHzPerS));

% Интегрирование по времени учитывает возможную добавочную точку траверза
row.rmsFullHz = sqrt(trapz(t, result.fullHz.^2) / T);
row.rmsResidualHz = sqrt(trapz(t, result.residualHz.^2) / T);
row.rmsFullRateHzPerS = sqrt(trapz(t, result.fullRateHzPerS.^2) / T);
row.rmsResidualRateHzPerS = sqrt(trapz(t, result.residualRateHzPerS.^2) / T);
end

function fig = plotPass(cfg, runId, data, tBS)
% Отдельные шкалы позволяют рассмотреть остаток и постоянную скорость дрейфа

% data — частоты и их производные из lls.metrics.compareCfo
% tBS — время от начала прохода до траверза БС, с

fig = figure(Name='Задача 1. Геометрическая компенсация', Color='white', Position=[80 80 1140 720]);
theme(fig, 'light');
layout = tiledlayout(fig, 2, 2, TileSpacing='compact', Padding='compact');
title(layout, 'Точная геометрическая компенсация Доплера', FontSize=16);
caption = 'ID прогона: %d     ·  Скорость: %g км/ч     ·   Координаты БС: (%g, %g) м';
subtitle(layout, sprintf(caption, runId, cfg.track.speedKmh, cfg.site.xM, cfg.site.yM));

t = data.timeS;
before = '#2064A2';
after = '#00776D';
drawPanel(layout, t, data.fullHz, tBS, 'Полный CFO', 'Гц', before);
drawPanel(layout, t, data.residualHz, tBS, 'Остаточный CFO', 'Гц', after);
drawPanel(layout, t, data.fullRateHzPerS, tBS, 'Скорость изменения полного CFO', 'Гц/с', before);
drawPanel(layout, t, data.residualRateHzPerS, tBS, 'Скорость изменения остатка', 'Гц/с', after);
xlabel(layout, 'Время от начала прохода, с');
end

function drawPanel(layout, t, values, tBS, heading, unit, color)
% Временная зависимость с отметкой траверза и пиковым значением по модулю

ax = nexttile(layout);
plot(ax, t, values, Color=color, LineWidth=2);
ax.FontSize = 11;
ax.Box = 'off';
ax.Toolbar.Visible = 'off';
grid(ax, 'on');
xlim(ax, [0 t(end)]);
xticks(ax, linspace(0, t(end), 9));
peak = max(abs(values));
margin = max(0.1 * peak, 0.01);
ylim(ax, [min(0, min(values))-margin, max(0, max(values))+margin]);
if tBS >= 0 && tBS <= t(end)
    xline(ax, tBS, ':', Color='#685F57', LineWidth=1.2);
end
title(ax, heading, FontSize=12);
subtitle(ax, sprintf('Максимум по модулю %.3f %s', peak, unit), Color=color);
ylabel(ax, unit);
end
