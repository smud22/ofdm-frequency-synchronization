function result = compareCfo(truth, geo)
% Сравнение полного CFO с остатком после геометрической компенсации

% Входные аргументы
% truth — данные канала из lls.physics.evaluate для прогона с генераторами
% geo — поправка из lls.rx.exactGeometry для тех же моментов времени

% Выходные аргументы
% result — результаты сравнения, по одному столбцу на каждую величину
%  timeS — время от начала прохода, с
%  fullHz — полный CFO, Гц
%  fullRateHzPerS — скорость изменения полного CFO, Гц/с
%  fullPhaseRad — развёрнутая фаза до компенсации, рад
%  residualHz — остаточный CFO, Гц
%  residualRateHzPerS — скорость изменения остаточного CFO, Гц/с
%  residualPhaseRad — развёрнутая фаза после компенсации, рад

result.timeS = truth.timeS;
result.fullHz = truth.cfoHz;
result.fullRateHzPerS = truth.cfoRateHzPerS;
result.fullPhaseRad = truth.phaseRad;
result.residualHz = truth.cfoHz - geo.freqHz;
result.residualRateHzPerS = truth.cfoRateHzPerS - geo.rateHzPerS;
result.residualPhaseRad = truth.phaseRad - geo.phaseRad;
end
