function state = movingAverage(state, rawHz)
% Обновление частотной поправки по последним доступным оценкам Moose

% Входные аргументы
% state — состояние из lls.rx.initSync или предыдущего кадра
% rawHz — одна оценка по принятой паре, Гц, NaN при нулевой корреляции

% Выходные аргументы
% state
%  historyHz — до W последних конечных оценок, Гц
%  freqHz — их среднее, до первой оценки 0 Гц

if ~isfinite(rawHz)
    return
end
state.historyHz(end+1, 1) = rawHz;
if numel(state.historyHz) > state.W
    state.historyHz(1) = [];
end
state.freqHz = mean(state.historyHz);
end
