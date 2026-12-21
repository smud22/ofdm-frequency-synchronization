function motion = trajectory(model, timeS)
% Движение по прямой при y = 0 в плоской системе координат БС и поезда

% Входные аргументы
% model — модель прохода из lls.config.validate или lls.scenario.makeRun
% timeS — момент времени или вектор моментов от 0 до model.timing.durationS включительно, с

% Выходные аргументы
% motion — данные о движении поезда
%  timeS — время от начала прохода, с
%  speedMps — постоянная скорость поезда, м/с
%  xM, yM — координаты поезда, м
%  vxMps, vyMps — проекции скорости, м/с
%  axMps2, ayMps2 — проекции ускорения, м/с²
%  rangeM — расстояние от поезда до БС, м

motion.timeS = double(timeS(:));
motion.speedMps = model.track.speedMps;
motion.xM = model.track.xStartM + motion.speedMps * motion.timeS;
motion.yM = zeros(size(motion.timeS));
motion.vxMps = repmat(motion.speedMps, size(motion.timeS));
motion.vyMps = zeros(size(motion.timeS));
motion.axMps2 = zeros(size(motion.timeS));
motion.ayMps2 = zeros(size(motion.timeS));
motion.rangeM = hypot(motion.xM - model.site.xM, motion.yM - model.site.yM);
end
