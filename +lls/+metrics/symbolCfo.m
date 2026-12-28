function freqHz = symbolCfo(phaseRad, endPhaseRad, frame, timing)
% Средняя частота на интервале каждого символа данных с префиксом по границам фазы

% Входные аргументы
% phaseRad — столбец развёрнутых фаз кадра без дискретной фазовой поправки, рад
% endPhaseRad — фаза на один такт позже последнего отсчёта кадра, рад
% frame — разметка кадра из lls.schedule.frame
% timing — параметры времени из lls.config.validate
%  symbolSamples — длина символа с префиксом, отсчёты
%  fsHz — частота дискретизации сигнала, Гц

% Выходные аргументы
% freqHz — столбец средних частот по информационным символам, Гц

first = frame.firstDataSample - frame.firstSample + 1;
L = timing.symbolSamples;
starts = (first:L:frame.numSamples).';
edges = [phaseRad(starts); endPhaseRad];
freqHz = diff(edges) * (timing.fsHz / (2*pi*L));
end
