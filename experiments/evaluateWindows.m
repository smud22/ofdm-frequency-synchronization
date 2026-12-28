function [summary, runs] = evaluateWindows(series, runIds)
% Полный приём с фиксированными окнами на независимых проходах при базовом SNR

% Входные аргументы
% series — серия для настройки окон
%  cfg — параметры сценария с выбранным для сравнения channel.snrDb, дБ
%  best — таблица выбора окон из lls.metrics.selectWindows
%  runIds — номера проходов, использованных при настройке
% runIds — вектор разных номеров новых проходов от 1

% Выходные аргументы
% summary — таблица по трём приёмникам для всего прохода и двух зон
%  zone, receiver, W, numRuns — участок, режим, окно и число проходов
%  numSymbols, numBits, numErrors — суммарные числа символов, битов и ошибок
%  biasHz, mseHz2, ber — смещение в Гц, MSE в Гц² и доля битовых ошибок
% runs — строки result.stats из lls.runPass с номерами новых проходов и SNR в дБ

if isempty(runIds) || any(ismember(runIds, series.runIds)) || numel(unique(runIds)) ~= numel(runIds)
    error('Для оценки нужны разные номера проходов, не использованные в подборе окон.');
end
cfg = series.cfg;
chosen = series.best(series.best.snrDb == cfg.channel.snrDb, :);
W1 = chosen.W(chosen.receiver == "Rx1");
W3 = chosen.W(chosen.receiver == "Rx3");
if ~isscalar(W1) || ~isscalar(W3)
    error('Нужны выбранные окна обоих приёмников для заданного SNR.');
end
n = numel(runIds);
rows = cell(n, 1);
for i = 1:n
    pass = lls.runPass(cfg, runIds(i), W1, W3);
    block = pass.stats;
    block.runId = repmat(runIds(i), height(block), 1);
    block.snrDb = repmat(cfg.channel.snrDb, height(block), 1);
    rows{i} = block;
end
runs = vertcat(rows{:});
% Порядок приёмников и зон одинаков во всех таблицах lls.metrics.summarize
summary = rows{1}(:, {'snrDb','zone','receiver','W'});
summary.numRuns = repmat(n, height(summary), 1);
total = @(v) sum(reshape(v, height(summary), n), 2);
summary.numSymbols = total(runs.numSymbols);
summary.numBits = total(runs.numBits);
summary.numErrors = total(runs.numErrors);
summary.biasHz = -total(runs.sumResidualHz) ./ summary.numSymbols;
summary.mseHz2 = total(runs.sumSquaredHz2) ./ summary.numSymbols;
summary.ber = summary.numErrors ./ summary.numBits;
end
