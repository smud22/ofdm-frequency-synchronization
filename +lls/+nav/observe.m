function obs = observe(motion)
% Точные данные о движении, доступные приемнику

% Входные аргументы
% motion — данные о движении поезда из lls.physics.trajectory или lls.physics.evaluate

% Выходные аргументы
% obs — данные приёмника, по одному столбцу на каждую величину
%  xM — координата поезда вдоль пути, м
%  yM — поперечная координата поезда, м
%  vxMps — проекция скорости на ось x, м/с
%  vyMps — проекция скорости на ось y, м/с

obs.xM = motion.xM;
obs.yM = motion.yM;
obs.vxMps = motion.vxMps;
obs.vyMps = motion.vyMps;
end
