function [fig, truth, model] = task1_cfo(cfg, runId)
% Выходные аргументы
% truth — данные из lls.physics.evaluate
%  timeS — время от начала прохода, с
%  oscHz — рассогласование частот генераторов, Гц
%  dopplerHz — доплеровский сдвиг, Гц
%  cfoHz — полный CFO, Гц
%  phaseRad — развёрнутая фаза канала, рад

if nargin < 1
    cfg = lls.config.baseline();
end
if nargin < 2
    runId = 1;
end

model = lls.scenario.makeRun(cfg, runId);
T = model.timing.durationS;
tBS = model.timing.traverseS;
timeS = linspace(0, T, 2001);
hasTraverse = tBS >= 0 && tBS <= T;
if hasTraverse
    timeS = unique([timeS, tBS]);
end
truth = lls.physics.evaluate(model, timeS);
t = truth.timeS;

fig = figure(Name='Задача 1. Полный CFO и фаза', Color='white', Position=[100 80 980 820]);
theme(fig, 'light');
layout = tiledlayout(fig, 3, 1, TileSpacing='compact', Padding='compact');
title(layout, 'Частотное рассогласование и фаза за проход', FontSize=16);
scenario = 'ID прогона: %d     ·     Скорость: %g км/ч     ·     Координаты БС: (%g, %g) м     ·     Несущая %g ГГц';
subtitle(layout, sprintf(scenario, runId, cfg.track.speedKmh, cfg.site.xM, cfg.site.yM, cfg.wave.fcHz / 1e9));

axOsc = nexttile(layout);
plot(axOsc, t, truth.oscHz, Color='#A65222', LineWidth=2);
ylabel(axOsc, 'Рассогласование, Гц');
title(axOsc, '1. Рассогласование частот генераторов без учёта доплеровского сдвига', FontSize=12);
params = 'Начальное рассогласование %+.2f Гц     ·     Дрейф %+.3f Гц/с';
subtitle(axOsc, sprintf(params, model.osc.offsetHz, model.osc.driftHzPerS), FontSize=10);

axCfo = nexttile(layout);
plot(axCfo, t, truth.cfoHz, Color='#2064A2', LineWidth=2.2);
hold(axCfo, 'on');
plot(axCfo, t, truth.dopplerHz, '--', Color='#6B7280', LineWidth=1.6);
ylabel(axCfo, 'Сдвиг, Гц');
title(axCfo, '2. Полный CFO = доплеровский сдвиг + рассогласование генераторов', FontSize=12);
yline(axCfo, 0, Color='#A1ACB7', HandleVisibility='off');
legend(axCfo, {'Полный CFO', 'Доплеровский сдвиг'}, Location='northeast', AutoUpdate='off', Box='off');

axPhase = nexttile(layout);
plot(axPhase, t, truth.phaseRad / 1000, Color='#00776D', LineWidth=2);
ylabel(axPhase, 'Фаза, тыс. рад');
xlabel(axPhase, 'Время от начала прохода, с');
title(axPhase, '3. Фаза сигнала, накопленная под действием полного CFO', FontSize=12);

for ax = [axOsc axCfo axPhase]
    xlim(ax, [0 T]);
    xticks(ax, linspace(0, T, 9));
    grid(ax, 'on');
    ax.FontSize = 11;
    ax.Box = 'off';
    ax.Toolbar.Visible = 'off';
    if hasTraverse
        xline(ax, tBS, ':', Color='#685F57', LineWidth=1.2);
    end
end
end
