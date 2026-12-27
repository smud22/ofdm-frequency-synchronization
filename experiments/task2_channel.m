function [fig, result] = task2_channel(cfg, runId, k)
% Сравнение созвездий и битовых ошибок одного кадра до компенсации CFO

% Выходные аргументы
% result — диагностические данные одного кадра
%  frame — разметка кадра из lls.schedule.frame
%  truth — движение, истинные частоты и фазы из lls.physics.at
%  tx, rx, noise — столбцы переданного сигнала, выхода полного канала и шума
%  power — мощности сигнала и шума из lls.channel.propagate
%  measuredSnrDb — отношение измеренных за кадр мощностей, дБ
%  stats — таблица числа битов, ошибок и BER, при отсутствии данных BER равна NaN

if nargin < 1
    cfg = lls.config.baseline();
end
if nargin < 2
    runId = 1;
end
if nargin < 3
    k = 0;
end

model = lls.scenario.makeRun(cfg, runId);
frame = lls.schedule.frame(model.timing, k);
sources = lls.ofdm.makeSources(model.wave, runId);
[tx, txBits] = lls.ofdm.transmit(frame, model.wave, sources);
[rx, truth, noise, power] = lls.channel.propagate(tx, frame, model);

% Два контрольных варианта используют те же отсчёты фазы и шума, что и полный канал
onlyNoise = lls.channel.apply(tx, 0, noise);
onlyCfo = lls.channel.apply(tx, truth.phaseRad, 0);
signals = {tx, onlyNoise, onlyCfo, rx};
mode = ["Идеальный канал"; "Только AWGN"; "Динамический CFO"; "Динамический CFO и AWGN"];
numBits = repmat(numel(txBits), 4, 1);
numErrors = zeros(4, 1);
points = cell(4, 1);
for i = 1:4
    [bits, points{i}] = lls.ofdm.receive(signals{i}, frame, model.wave);
    numErrors(i) = nnz(bits ~= txBits);
end
ber = numErrors ./ numBits;

result.frame = frame;
result.truth = truth;
result.tx = tx;
result.rx = rx;
result.noise = noise;
result.power = power;
result.measuredSnrDb = 10 * log10(power.tx / mean(abs(noise).^2));
result.stats = table(mode, numBits, numErrors, ber);

fig = figure(Name='Задача 2. Канал связи', Color='white', Position=[100 80 960 880]);
theme(fig, 'light');
layout = tiledlayout(fig, 2, 2, 'TileSpacing', 'compact', 'Padding', 'compact');
title(layout, 'Созвездие QPSK до компенсации частоты и фазы', 'FontSize', 16);
if frame.numDataSymbols == 0
    subtitle(layout, 'Кадр содержит только опоры. Данных для оценки BER нет');
    return
end
info = 'ID прогона %d    ·    SNR %g дБ    ·    CFO в начале кадра %+.2f Гц';
subtitle(layout, sprintf(info, runId, cfg.channel.snrDb, truth.cfoHz(1)));

% Общий масштаб сохраняет видимый разброс точек при изменении условий
limit = 1.5;
for i = 1:4
    limit = max(limit, 1.05 * max(abs(points{i}), [], 'all'));
end
for i = 1:4
    ax = nexttile(layout);
    data = points{i};
    plot(ax, real(data(:)), imag(data(:)), '.', 'Color', '#4785B9', 'MarkerSize', 4);
    hold(ax, 'on');
    plot(ax, real(data(:, 1)), imag(data(:, 1)), '.', 'Color', '#CB521D', 'MarkerSize', 10);
    hold(ax, 'off');
    axis(ax, 'equal');
    xlim(ax, [-limit limit]);
    ylim(ax, [-limit limit]);
    xline(ax, 0, 'Color', '#657485');
    yline(ax, 0, 'Color', '#657485');
    grid(ax, 'on');
    ax.Box = 'off';
    ax.FontSize = 10;
    title(ax, mode(i), 'FontSize', 13);
    subtitle(ax, sprintf('Ошибок %d    ·    BER = %.4g', numErrors(i), ber(i)));
    xlabel(ax, 'I');
    ylabel(ax, 'Q');
end
key = legend(ax, 'Все символы', 'Первый символ', 'Orientation', 'horizontal');
key.Layout.Tile = 'south';
end
