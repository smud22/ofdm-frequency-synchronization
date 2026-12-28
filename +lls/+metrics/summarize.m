function stats = summarize(series, specs, bitsPerSymbol)
% Расчёт смещения оценки CFO, MSE и BER по проходу и двум зонам пути

% Входные аргументы
% series — ряды по информационным символам, столбцы матриц в порядке приёмников
%  xM — столбец истинных координат в серединах символов, м
%  residualHz — матрица средних остаточных частот за символ, Гц
%  sampleMseHz2 — матрица средних квадратов мгновенного остатка за символ, Гц
%  bitErrors — матрица числа ошибочных битов в каждом символе
% specs — массив параметров из lls.rx.specs
% bitsPerSymbol — число информационных битов в одном символе данных

% Выходные аргументы
% stats — таблица с одной строкой на сочетание зоны и приёмника
%  zone, receiver, W — участок, приёмник и окно в оценках, NaN для Rx2
%  numSymbols, numBits, numErrors — числа символов, переданных и ошибочных битов
%  sumResidualHz, sumSquaredHz2 — суммы остатков в Гц и их квадратов
%  biasHz, mseHz2, ber — смещение оценки в Гц, MSE и доля битовых ошибок
%  sampleMseHz2 — средний квадрат мгновенного остатка по отсчётам

near = abs(series.xM) <= 50;
masks = [true(size(near)) near ~near];
labels = ["Весь проход"; "|x| ≤ 50 м"; "|x| > 50 м"];
n = numel(specs);
zone = repelem(labels, n);
receiver = repmat(["Rx1"; "Rx2"; "Rx3"], 3, 1);
W = repmat([specs.W].', 3, 1);
numSymbols = repelem(sum(masks, 1).', n);
numBits = numSymbols * bitsPerSymbol;
numErrors = zeros(3*n, 1);
sumResidualHz = zeros(3*n, 1);
sumSquaredHz2 = zeros(3*n, 1);
sampleMseHz2 = nan(3*n, 1);
for i = 1:3
    rows = (i-1)*n + (1:n);
    selected = masks(:, i);
    residual = series.residualHz(selected, :);
    sumResidualHz(rows) = sum(residual, 1).';
    sumSquaredHz2(rows) = sum(residual.^2, 1).';
    numErrors(rows) = sum(series.bitErrors(selected, :), 1).';
    sampleMseHz2(rows) = mean(series.sampleMseHz2(selected, :), 1).';
end

% Остаток равен истине минус оценка, знак смещения оценки противоположный
biasHz = -sumResidualHz ./ numSymbols;
mseHz2 = sumSquaredHz2 ./ numSymbols;
ber = numErrors ./ numBits;
stats = table(zone, receiver, W, numSymbols, numBits, numErrors, biasHz, mseHz2, ber);
stats.sumResidualHz = sumResidualHz;
stats.sumSquaredHz2 = sumSquaredHz2;
stats.sampleMseHz2 = sampleMseHz2;
end
