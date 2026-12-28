function [fig, result, detail] = task2_pass(cfg, runId, W1, W3)
% Моделирование полного прохода и построение графиков метрик и частоты

% Входные аргументы
% cfg — параметры сценария, по умолчанию lls.config.baseline()
% runId — номер прогона от 1, по умолчанию 1
% W1 — число оценок полного CFO в окне Rx1, по умолчанию 8 для иллюстрации
% W3 — число оценок остатка в окне Rx3, по умолчанию 8 для иллюстрации

% Выходные аргументы
% fig — профили MSE, смещения оценки и BER по координате
% result — ряды по информационным символам и сводка из lls.runPass
% detail — истинный и оценённый CFO на проходе и вблизи траверза

if nargin < 1
    cfg = lls.config.baseline();
end
if nargin < 2
    runId = 1;
end
if nargin < 3
    W1 = 8;
end
if nargin < 4
    W3 = 8;
end
result = lls.runPass(cfg, runId, W1, W3);
[fig, detail] = plotPass(result);
end
