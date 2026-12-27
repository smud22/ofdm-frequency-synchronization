function frame = frame(timing, k)
% Разметка очередного кадра по абсолютным номерам отсчётов прохода

% Входные аргументы
% timing — параметры времени из lls.config.validate
% k — целый номер кадра от 0 до timing.numFrames − 1

% Выходные аргументы
% frame — границы кадра и число передаваемых символов
%  index — номер кадра от нуля
%  firstSample — абсолютный номер первого отсчёта первой опоры
%  firstDataSample — номер отсчёта сразу после второй опоры
%  numSymbols — число полных OFDM-символов, включая обе опоры
%  numDataSymbols — число информационных OFDM-символов
%  numSamples — число отсчётов кадра с учётом префиксов

if k < 0 || k >= timing.numFrames || mod(k, 1) ~= 0
    error('Нужен целый номер кадра с полной опорной парой в пределах прохода.');
end

L = timing.symbolSamples;
frame.index = k;
frame.firstSample = k * timing.frameSamples;
frame.firstDataSample = frame.firstSample + 2 * L;
remaining = timing.numSymbols - frame.firstSample / L;
frame.numSymbols = min(timing.frameSamples / L, remaining);
frame.numDataSymbols = frame.numSymbols - 2;
frame.numSamples = frame.numSymbols * L;
end
