function [oscHz, oscPhaseRad] = oscillator(osc, timeS)
% Рассогласование генераторов и его вклад в накопленную фазу

% Входные аргументы
% osc — параметры генераторов из model.osc для одного прохода
%  offsetHz — начальное рассогласование частот, Гц
%  driftHzPerS — постоянная скорость дрейфа, Гц/с
% timeS — момент времени или вектор моментов от начала прохода, с

% Выходные аргументы
% oscHz — рассогласование частот генераторов в заданные моменты времени, Гц
% oscPhaseRad — набег фазы из-за рассогласования генераторов от начала прохода, рад

t = double(timeS(:));
oscHz = osc.offsetHz + osc.driftHzPerS * t;
oscPhaseRad = 2*pi * (osc.offsetHz * t + osc.driftHzPerS * t.^2 / 2);
end
