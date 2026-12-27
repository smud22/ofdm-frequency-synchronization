function [freqHz, z, products] = moose(pair, wave, fsHz)
% Оценка частотного рассогласования по двум одинаковым опорным OFDM-символам

% Входные аргументы
% pair — столбец отсчётов двух последовательных принятых опор с префиксами
% wave — параметры OFDM из lls.config.validate
%  fftSize — число полезных отсчётов одной опоры
%  cpLength — длина циклического префикса, отсчёты
% fsHz — частота дискретизации сигнала, Гц

% Выходные аргументы
% freqHz — одна оценка частоты в Гц без усреднения
% z — комплексная сумма произведений соответствующих отсчётов
% products — столбец комплексных слагаемых

L = wave.fftSize + wave.cpLength;
symbols = reshape(pair, L, 2);
p1 = symbols(wave.cpLength+1:end, 1);
p2 = symbols(wave.cpLength+1:end, 2);

% Префикс не входит в сумму, но входит в интервал между повторениями
products = conj(p1) .* p2;
z = sum(products);
if z == 0
    freqHz = NaN;
    return
end
T = L / fsHz;
freqHz = angle(z) / (2*pi*T);
end
