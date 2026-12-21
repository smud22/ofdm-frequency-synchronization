function [fHz, rateHzPerS, phaseRad] = doppler(site, motion, fcHz, initialRangeM)
% Доплеровский сдвиг для неподвижной БС и произвольного движения в плоскости

% Входные аргументы
% site — координаты неподвижной БС
%  xM — координата БС по оси x, м
%  yM — координата БС по оси y, м
% motion — данные о движении поезда в виде столбцов одинаковой длины
%  xM, yM — координаты поезда, м
%  vxMps, vyMps — проекции скорости, м/с
%  axMps2, ayMps2 — проекции ускорения, м/с², нужны для расчёта rateHzPerS
% fcHz — положительная несущая частота, Гц
% initialRangeM — расстояние до БС при t = 0, м

% Выходные аргументы
% fHz — доплеровский сдвиг, Гц
% rateHzPerS — скорость изменения сдвига, Гц/с 
% phaseRad — доплеровская фаза от начала прохода, рад

dx = motion.xM - site.xM;
dy = motion.yM - site.yM;
r = hypot(dx, dy);
if any(r == 0)
    error('При совпадении координат поезда и БС направление не определено.');
end

% Единичный вектор от БС к поезду и скорость изменения дальности
ux = dx ./ r;
uy = dy ./ r;
radialMps = ux .* motion.vxMps + uy .* motion.vyMps;
cMps = 3e8;
cyclesPerM = fcHz / cMps;
fHz = -cyclesPerM * radialMps;

if nargout > 1
    transverseMps = ux .* motion.vyMps - uy .* motion.vxMps;
    radialAccelMps2 = ux .* motion.axMps2 + uy .* motion.ayMps2;
    rangeAccelMps2 = radialAccelMps2 + transverseMps.^2 ./ r;
    rateHzPerS = -cyclesPerM * rangeAccelMps2;
end

if nargout > 2
    % Интеграл радиальной скорости равен изменению дальности с момента t = 0
    phaseRad = -2*pi * cyclesPerM * (r - initialRangeM);
end
end
