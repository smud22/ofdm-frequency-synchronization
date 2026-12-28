function [curves, best] = selectWindows(runs)
% Выбор окна по минимуму средней MSE за весь проход отдельно для каждого SNR и режима

% Входные аргументы
% runs — полная таблица измерений из lls.sweepWindows
%  runId, snrDb, receiver, W — номер прогона, SNR в дБ, приёмник и число оценок
%  mseHz2, nearHz2, farHz2 — MSE по проходу и зонам, Гц
%  biasHz — смещение оценки по проходу, Гц

% Выходные аргументы
% curves — средние по прогонам для каждого окна
%  snrDb, receiver, W, numRuns — SNR в дБ, режим, окно и число проходов
%  mseHz2, nearHz2, farHz2, biasHz — средние MSE в Гц² и смещение в Гц
%  seHz2 — стандартная ошибка среднего MSE по независимым проходам, Гц
%  gapHz2, gapSeHz2 — средняя парная разность с лучшим окном и её стандартная ошибка, Гц
%  selected — признак выбранного окна, при равенстве выбираем меньшее
% best — выбранные строки curves с диагностикой устойчивости выбора
%  nextW, nextGapHz2, nextSeHz2 — второе окно по MSE, разность и её стандартная ошибка в Гц
%  separated — разность с каждым другим окном превышает две стандартные ошибки

snr = unique(runs.snrDb);
modes = unique(runs.receiver);
windows = unique(runs.W);
ids = unique(runs.runId);
n = numel(ids);
m = numel(windows);
blocks = cell(numel(snr), numel(modes));
for j = 1:numel(modes)
    for i = 1:numel(snr)
        part = runs(runs.snrDb == snr(i) & runs.receiver == modes(j), :);
        part = sortrows(part, {'W','runId'});
        valid = isequal(part.runId, repmat(ids, m, 1)) && isequal(part.W, repelem(windows, n));
        if ~valid || any(~isfinite(part.mseHz2))
            error('Для сравнения нужны одни и те же прогоны без повторов и конечные MSE по всему пути.');
        end
        % В каждом столбце одно окно, в каждой строке один общий проход
        values = reshape(part.mseHz2, n, m);
        [~, winner] = min(mean(values, 1));
        diffHz2 = values - values(:, winner);
        block = part(1:n:end, {'snrDb','receiver','W'});
        block.numRuns = repmat(n, m, 1);
        block.mseHz2 = mean(values, 1).';
        block.nearHz2 = mean(reshape(part.nearHz2, n, m), 1).';
        block.farHz2 = mean(reshape(part.farHz2, n, m), 1).';
        block.biasHz = mean(reshape(part.biasHz, n, m), 1).';
        block.seHz2 = std(values, 0, 1).' / sqrt(n);
        block.gapHz2 = mean(diffHz2, 1).';
        block.gapSeHz2 = std(diffHz2, 0, 1).' / sqrt(n);
        if n == 1
            block.seHz2(:) = NaN;
            block.gapSeHz2(:) = NaN;
        end
        block.selected = windows == windows(winner);
        blocks{i, j} = block;
    end
end
curves = vertcat(blocks{:});
best = curves(curves.selected, 1:9);
best.nextW = nan(height(best), 1);
best.nextGapHz2 = nan(height(best), 1);
best.nextSeHz2 = nan(height(best), 1);
best.separated = false(height(best), 1);
for i = 1:height(best)
    block = blocks{i};
    others = block(~block.selected, :);
    if ~isempty(others)
        [best.nextGapHz2(i), second] = min(others.gapHz2);
        best.nextW(i) = others.W(second);
        best.nextSeHz2(i) = others.gapSeHz2(second);
        best.separated(i) = all(others.gapHz2 > 2 * others.gapSeHz2);
    end
end
end
