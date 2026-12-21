function truth = at(model, n)
% Получение физических величин по номерам отсчётов

% Входные аргументы
% model — модель прохода с генераторами (lls.scenario.makeRun) или без них (lls.config.validate)
% n — номер отсчёта или вектор целых номеров от 0 до model.timing.numSamples - 1

% Выходные аргументы
% truth — данные о движении и Доплере из lls.physics.evaluate в порядке запроса отсчётов
%  Для модели из makeRun также доступны рассогласование генераторов, полный CFO и фаза

timeS = double(n(:)) / model.timing.fsHz;
truth = lls.physics.evaluate(model, timeS);
end
