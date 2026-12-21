function geo = exactGeometry(site, obs, fcHz, initialRangeM)
% Геометрическая поправка для точной навигации и равномерного прямолинейного движения

% Входные аргументы
% site — координаты БС в полях xM и yM, м
% obs — данные приёмника из lls.nav.observe
%  xM, yM — координаты поезда, м
%  vxMps, vyMps — проекции скорости, м/с
% fcHz — несущая частота, Гц
% initialRangeM — расстояние до БС по данным навигации при t = 0

% Выходные аргументы
% geo — геометрическая поправка, по одному столбцу на каждую величину
%  freqHz — доплеровский сдвиг по данным приёмника, Гц
%  rateHzPerS — скорость изменения сдвига, Гц/с
%  phaseRad — доплеровская фаза от начала прохода, рад
%  rotation — комплексный множитель для снятия этой фазы с сигнала

obs.axMps2 = 0;
obs.ayMps2 = 0;
[geo.freqHz, geo.rateHzPerS, geo.phaseRad] = lls.physics.doppler(site, obs, fcHz, initialRangeM);
geo.rotation = exp(-1j * geo.phaseRad);
end
