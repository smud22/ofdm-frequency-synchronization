function [tx, bits, grid] = transmit(frame, wave, sources)
% Формирование временных отсчётов кадра с двумя одинаковыми опорами и данными QPSK

% Входные аргументы
% frame — разметка кадра из lls.schedule.frame
% wave — параметры OFDM из lls.config.validate
% sources — источники опоры и информационных битов из lls.ofdm.makeSources

% Выходные аргументы
% tx — комплексный столбец из frame.numSamples отсчётов с префиксами
% bits — логический столбец информационных битов по порядку символов, без опор
% grid — матрица входов IFFT, строки в порядке FFT, столбцы по времени

% Для произвольного доступа к кадрам используем номер подпотока от единицы
stream = sources.dataStream;
stream.Substream = frame.index + 1;
numBits = wave.bitsPerSymbol * frame.numDataSymbols;
bits = rand(stream, numBits, 1) >= 0.5;
data = reshape(lls.ofdm.qpskModulate(bits), numel(wave.activeBins), frame.numDataSymbols);

grid = zeros(wave.fftSize, frame.numSymbols);
grid(wave.activeBins, :) = [sources.reference sources.reference data];
useful = ifft(grid, [], 1);
% Копируем последние 9 отсчётов каждого символа в его начало
withPrefix = [useful(end-wave.cpLength+1:end, :); useful];
tx = withPrefix(:);
end
