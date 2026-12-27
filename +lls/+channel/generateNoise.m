function [noise, noisePower] = generateNoise(numSamples, txPower, snrDb, runId, k)
% Формирование воспроизводимого комплексного белого гауссовского шума для кадра

% Входные аргументы
% numSamples — число отсчётов кадра с опорной парой и префиксами
% txPower — средняя мощность временных отсчётов передатчика за кадр
% snrDb — заданное отношение мощностей сигнала и шума, дБ, +Inf отключает шум
% runId — номер прогона от 1 до 2^32 − 1
% k — целый номер кадра от нуля

% Выходные аргументы
% noise — столбец из numSamples комплексных отсчётов шума
% noisePower — заданная средняя мощность комплексного шума

noisePower = txPower * 10^(-snrDb / 10);
if noisePower == 0
    noise = zeros(numSamples, 1);
    return
end

stream = RandStream('Philox', 'Seed', runId);
stream.Substream = k + 1;
sigma = sqrt(noisePower / 2);
samples = randn(stream, 2, numSamples);
noise = sigma * complex(samples(1, :).', samples(2, :).');
end
