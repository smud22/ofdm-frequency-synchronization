function specs = specs(wave, site, fsHz, W1, W3)
% Подготовка известных приёмникам параметров и независимых длин окон

% Входные аргументы
% wave — параметры OFDM из lls.config.validate
% site — координаты БС в полях xM и yM, м
% fsHz — частота дискретизации сигнала, Гц
% W1 — число оценок полного CFO в окне Rx1
% W3 — число оценок остаточного CFO в окне Rx3


specs = struct('mode', {"signal", "geometry", "hybrid"}, 'W', {W1, NaN, W3});
for j = 1:numel(specs)
    specs(j).wave = wave;
    specs(j).site = site;
    specs(j).fsHz = fsHz;
end
end
