function [fig, series] = task2_windows(cfg, runIds, snrGrid, windows)
% Подбор длины окна для Rx1 и Rx3 по средней MSE на полных проходах

% Входные аргументы
% cfg — параметры сценария, по умолчанию lls.config.baseline()
% runIds — номера независимых проходов
% snrGrid — вектор уровней SNR в дБ
% windows — вектор длин окон в оценках Moose

% Выходные аргументы
% series — результаты из lls.sweepWindows с дополнительными полями
%  curves — средние MSE и парные разности по всем окнам
%  best — выбранные окна и показатели устойчивости минимума

if nargin < 1
    cfg = lls.config.baseline();
end
if nargin < 2
    runIds = 1:20;
end
if nargin < 3
    snrGrid = 0:5:30;
end
if nargin < 4
    windows = 2.^(0:6);
end
series = lls.sweepWindows(cfg, runIds, snrGrid, windows);
[series.curves, series.best] = lls.metrics.selectWindows(series.runs);
fig = plotWindows(series);
end
