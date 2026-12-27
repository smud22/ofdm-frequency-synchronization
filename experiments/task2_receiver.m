function [fig, result] = task2_receiver(cfg, runId, k)
% Сравнение переданных и восстановленных битов одного кадра без шума, CFO и сдвига фазы

% Входные аргументы
% cfg — параметры сценария, по умолчанию lls.config.baseline()
% runId — номер прогона от 1, по умолчанию 1
% k — номер кадра от нуля, по умолчанию 0

% Выходные аргументы
% fig — окно с созвездием и первыми битами кадра
% result — результаты приёма одного кадра
%  frame — разметка кадра из lls.schedule.frame
%  txBits, rxBits — столбцы переданных и восстановленных информационных битов
%  data — матрица принятых символов QPSK в порядке активных поднесущих
%  numBits, numErrors — число переданных битов и число ошибочных решений
%  ber — доля битовых ошибок, NaN для кадра без данных
%  maxSymbolError — максимальный модуль ошибки символа QPSK, NaN для кадра без данных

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
[tx, txBits, bins] = lls.ofdm.transmit(frame, wave, sources);

% Идеальный канал передаёт отсчёты без изменений
rx = tx;
[rxBits, data] = lls.ofdm.receive(rx, frame, wave);

% Только при расчёте метрик используем переданные биты и сетку передатчика
result.frame = frame;
result.txBits = txBits;
result.rxBits = rxBits;
result.data = data;
result.numBits = numel(txBits);
result.numErrors = nnz(rxBits ~= txBits);
result.ber = NaN;
result.maxSymbolError = NaN;
if result.numBits > 0
    result.ber = result.numErrors / result.numBits;
    sent = bins(wave.activeBins, 3:end);
    result.maxSymbolError = max(abs(data - sent), [], 'all');
end

fig = figure(Name='Задача 2. Идеальный OFDM-приёмник', Color='white', Position=[100 100 1040 550]);
theme(fig, 'light');
layout = tiledlayout(fig, 1, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
title(layout, 'Приём OFDM-кадра без шума и частотного рассогласования', 'FontSize', 16);
if result.numBits == 0
    subtitle(layout, 'Кадр содержит только опорную пару. Данных для оценки BER нет');
    return
end
info = 'Прогон %d     ·     Кадр %d     ·     Ошибок %d из %d бит     ·     BER = %.4g';
subtitle(layout, sprintf(info, runId, k, result.numErrors, result.numBits, result.ber));

ax = nexttile(layout);
plot(ax, real(data(:)), imag(data(:)), 'o', MarkerFaceColor='#00776D', MarkerEdgeColor='white', MarkerSize=10);
axis(ax, 'equal');
xlim(ax, [-1.15 1.15]);
ylim(ax, [-1.15 1.15]);
xline(ax, 0, 'Color', '#68737D');
yline(ax, 0, 'Color', '#68737D');
levels = [1 1 -1 -1] / sqrt(2);
text(ax, levels, [0.87 -0.87 0.87 -0.87], {'00','01','10','11'}, HorizontalAlignment='center', FontWeight='bold');
xlabel(ax, 'Действительная часть I');
ylabel(ax, 'Мнимая часть Q');
title(ax, sprintf('Созвездие QPSK   ·   %d символов', numel(data)));

axBits = nexttile(layout);
count = min(16, result.numBits);
edges = 0.5:count+0.5;
hold(axBits, 'on');
stairs(axBits, edges, 2 + double(txBits([1:count count])), 'Color', '#2064A2', 'LineWidth', 2);
stairs(axBits, edges, double(rxBits([1:count count])), 'Color', '#00776D', 'LineWidth', 2);
hold(axBits, 'off');
xlim(axBits, [0.5 count+0.5]);
ylim(axBits, [-0.5 3.5]);
xticks(axBits, 1:count);
yticks(axBits, 0:3);
yticklabels(axBits, {'Rx   0','Rx   1','Tx   0','Tx   1'});
xlabel(axBits, 'Номер информационного бита');
title(axBits, 'Переданные и восстановленные биты');
for a = [ax axBits]
    grid(a, 'on');
    a.Box = 'off';
    a.FontSize = 11;
end
end
