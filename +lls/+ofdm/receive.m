function [bits, data] = receive(rx, frame, wave)
% Входные аргументы
% rx — столбец комплексных отсчётов кадра с опорной парой и префиксами
% frame — разметка кадра из lls.schedule.frame
%  firstSample — абсолютный номер первого отсчёта кадра
%  firstDataSample — абсолютный номер начала данных с префиксом
%  numDataSymbols — число полных информационных OFDM-символов
% wave — параметры сигнала из lls.config.validate
%  fftSize — число отсчётов полезной части символа
%  cpLength — длина циклического префикса, отсчёты
%  activeBins — индексы строк FFT в порядке передачи символов QPSK

% Выходные аргументы
% bits — логический столбец информационных битов без опор
% data — матрица принятых символов QPSK, строки по активным частотам, столбцы по времени

% В конце прохода может поместиться только опорная пара
if frame.numDataSymbols == 0
    data = zeros(numel(wave.activeBins), 0);
    bits = false(0, 1);
    return
end

% Переводим абсолютную границу данных в индекс внутри текущего кадра
first = frame.firstDataSample - frame.firstSample + 1;
L = wave.fftSize + wave.cpLength;
symbols = reshape(rx(first:end), L, frame.numDataSymbols);
useful = symbols(wave.cpLength+1:end, :);
bins = fft(useful, [], 1);
data = bins(wave.activeBins, :);
bits = lls.ofdm.qpskDemodulate(data);
end
