function [corrected, state, info, phaseRad] = synchronize(rx, frame, referencePair, rawHz, state)
% Частотная и фазовая коррекция кадра с сохранением состояния до следующей пары

% Входные аргументы
% rx — столбец отсчётов кадра после возможного снятия геометрической фазы
% frame — разметка очередного кадра из lls.schedule.frame
% referencePair — столбец известных отсчётов двух опор с префиксами
% rawHz — оценка Moose до коррекции по сигналу, Гц, NaN при отсутствии оценки
% state — состояние из lls.rx.initSync или предыдущего вызова lls.rx.synchronize

% Выходные аргументы
% corrected — столбец отсчётов кадра для lls.ofdm.receive, включая обе опоры
% state — состояние синхронизации на границе следующего кадра
%  phaseRad — накопленная фаза частотной поправки без фазовой коррекции, рад
%  offsetRad — удерживаемая поправка по опорной паре, рад
%  freqHz — частота по сигналу до следующего обновления, Гц
%  nextSample — абсолютный номер отсчёта сразу после кадра
% info — диагностика на границе данных
%  phaseRad — развёрнутая фаза накопителя перед сменой частоты, рад
%  estimateRad — оценка фазы по паре, рад
%  count — число доступных оценок в окне
% phaseRad — столбец фаз частотного накопителя по отсчётам без поправки offsetRad, рад

B = frame.firstDataSample - frame.firstSample;
D = frame.numSamples - B;
pair = rx(1:B);

% До границы данных действует прежняя частота и прежняя фазовая поправка
oldStep = 2*pi*state.freqHz / state.fsHz;
pairPhase = state.phaseRad + oldStep * (0:B-1).';
info.phaseRad = state.phaseRad + oldStep * B;
corrected = rx;
corrected(1:B) = pair .* exp(-1j * (pairPhase + state.offsetRad));

% Новую частоту используем для переноса измерений к границе и для следующих данных
state = lls.rx.movingAverage(state, rawHz);
info.count = numel(state.historyHz);
info.estimateRad = lls.rx.estimatePhase(pair, referencePair, state.freqHz, state.fsHz);
if isfinite(info.estimateRad)
    state.offsetRad = angle(exp(1j * (info.estimateRad - info.phaseRad)));
end

% Накопитель продолжает движение с прежнего значения на границе данных
step = 2*pi*state.freqHz / state.fsHz;
dataPhase = info.phaseRad + step * (0:D-1).';
corrected(B+1:end) = rx(B+1:end) .* exp(-1j * (dataPhase + state.offsetRad));
state.phaseRad = info.phaseRad + step * D;
state.nextSample = frame.firstSample + frame.numSamples;
if nargout > 3
    phaseRad = [pairPhase; dataPhase];
end
end
