function [samples, grid] = modulate(active, wave)
% Формирование временных отсчётов OFDM с префиксом по активным поднесущим

% Входные аргументы
% active — матрица QPSK, строки по активным поднесущим, столбцы по времени
% wave — параметры сигнала из lls.config.validate
%  activeBins — номера строк частотной сетки в порядке передачи
%  fftSize — число отсчётов полезной части OFDM-символа
%  cpLength — длина префикса, отсчёты

% Выходные аргументы
% samples — комплексный столбец отсчётов с префиксами
% grid — матрица входов IFFT, строки в порядке FFT, столбцы по времени

grid = zeros(wave.fftSize, size(active, 2));
grid(wave.activeBins, :) = active;
useful = ifft(grid, [], 1);
withPrefix = [useful(end-wave.cpLength+1:end, :); useful];
samples = withPrefix(:);
end
