function phaseRad = estimatePhase(pair, referencePair, freqHz, fsHz)
% Оценка фазы на границе данных по обеим опорам с префиксами

% Входные аргументы
% pair — столбец отсчётов принятой пары после возможного снятия геометрической фазы
% referencePair — столбец известных отсчётов пары из lls.ofdm.makeSources
% freqHz — новая частотная поправка по сигналу, Гц
% fsHz — частота дискретизации, Гц

% Выходные аргументы
% phaseRad — фаза к первому отсчёту после пары в пределах +-π, рад

% Последний отсчёт пары отделён от границы данных одним тактом
toBoundaryS = (numel(pair):-1:1).' / fsHz;
products = conj(referencePair) .* pair;
z = sum(products .* exp(1j * 2*pi*freqHz * toBoundaryS));
if z == 0
    phaseRad = NaN;
else
    phaseRad = angle(z);
end
end
