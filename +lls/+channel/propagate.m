function [rx, truth, noise, power] = propagate(tx, frame, model)
% Прохождение одного OFDM-кадра через канал с динамическим CFO и комплексным AWGN

% Входные аргументы
% tx — столбец отсчётов кадра из lls.ofdm.transmit с опорной парой и префиксами
% frame — разметка кадра из lls.schedule.frame
%  firstSample — абсолютный номер первого отсчёта кадра от начала прохода
%  numSamples — число отсчётов кадра
%  index — номер кадра от нуля
% model — модель прохода из lls.scenario.makeRun
%  channel.snrDb — отношение мощностей сигнала и шума, дБ

% Выходные аргументы
% rx — столбец отсчётов для всех приёмников до компенсации
% truth — физические величины из lls.physics.at для канала и расчёта метрик
% noise — столбец добавленных отсчётов шума для диагностики
% power — средние мощности во временной области
%  tx — измеренная мощность сигнала за кадр
%  noise — заданная мощность комплексного шума

n = frame.firstSample + (0:frame.numSamples-1).';
truth = lls.physics.at(model, n);

power.tx = mean(abs(tx).^2);
snrDb = model.channel.snrDb;
[noise, power.noise] = lls.channel.generateNoise(frame.numSamples, power.tx, snrDb, model.runId, frame.index);
rx = lls.channel.apply(tx, truth.phaseRad, noise);
end
