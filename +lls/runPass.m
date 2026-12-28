function result = runPass(cfg, runId, W1, W3)
% Моделирование одного полного прохода с общим сигналом для трёх приёмников

% Входные аргументы
% cfg — параметры сценария в формате lls.config.baseline()
% runId — номер прогона от 1
% W1 — длина окна Rx1 в оценках полного CFO
% W3 — длина окна Rx3 в оценках остаточного CFO

% Выходные аргументы
% result — результаты прохода для воспроизведения и последующей сводки
%  model — модель из lls.scenario.makeRun с номером прогона и параметрами генераторов
%  specs — параметры трёх приёмников в порядке Rx1, Rx2, Rx3
%  series — ряды по символам данных, столбцы матриц в порядке приёмников
%  series.frameIndex — номер кадра от нуля
%  series.timeS, series.xM — время от начала прохода в с и координата в м в середине символа
%  series.trueHz — столбец средних истинных CFO, Гц
%  series.estimateHz, series.residualHz — матрицы средних оценок и остатков, Гц
%  series.sampleMseHz2 — средний квадрат мгновенного остатка за символ
%  series.bitErrors — число ошибок в каждом информационном символе
%  stats — таблица по проходу и зонам из lls.metrics.summarize

model = lls.scenario.makeRun(cfg, runId);
timing = model.timing;
wave = model.wave;
specs = lls.rx.specs(wave, model.site, timing.fsHz, W1, W3);
states = cell(1, numel(specs));
sources = lls.ofdm.makeSources(wave, runId);
input.referencePair = sources.referencePair;

% Для прохода с неполной последней парой учитываются только переданные символы
if timing.numFrames == 0
    error('За проход не помещается ни одной полной опорной пары.');
end
last = lls.schedule.frame(timing, timing.numFrames-1);
numData = (timing.numFrames-1) * (wave.period-2) + last.numDataSymbols;
L = timing.symbolSamples;
series.frameIndex = zeros(numData, 1);
series.timeS = zeros(numData, 1);
series.trueHz = zeros(numData, 1);
series.estimateHz = zeros(numData, numel(specs));
series.sampleMseHz2 = zeros(numData, numel(specs));
series.bitErrors = zeros(numData, numel(specs));

% Храним временные отсчёты только очередного кадра
for k = 0:timing.numFrames-1
    frame = lls.schedule.frame(timing, k);
    [tx, bits] = lls.ofdm.transmit(frame, wave, sources);
    [rx, truth] = lls.channel.propagate(tx, frame, model);
    input.rx = rx;
    input.obs = lls.nav.observe(truth);
    input.frame = frame;
    D = frame.numDataSymbols;
    rows = k * (wave.period-2) + (1:D);
    if D > 0
        first = frame.firstDataSample - frame.firstSample + 1;
        edgeS = (frame.firstSample + frame.numSamples) / timing.fsHz;
        edge = lls.physics.evaluate(model, edgeS);
        series.frameIndex(rows) = k;
        series.timeS(rows) = (frame.firstDataSample + ((0:D-1).' + 0.5) * L) / timing.fsHz;
        series.trueHz(rows) = lls.metrics.symbolCfo(truth.phaseRad, edge.phaseRad, frame, timing);
    end

    for j = 1:numel(specs)
        [out, states{j}] = lls.rx.step(input, specs(j), states{j});
        if D == 0
            continue
        end
        series.estimateHz(rows, j) = lls.metrics.symbolCfo(out.phaseRad, out.endPhaseRad, frame, timing);
        sampleError = truth.cfoHz(first:end) - out.cfoHz(first:end);
        series.sampleMseHz2(rows, j) = mean(reshape(sampleError.^2, L, D), 1).';
        errors = reshape(out.bits ~= bits, wave.bitsPerSymbol, D);
        series.bitErrors(rows, j) = sum(errors, 1).';
    end
end

motion = lls.physics.trajectory(model, series.timeS);
series.xM = motion.xM;
series.residualHz = series.trueHz - series.estimateHz;
result.model = model;
result.specs = specs;
result.series = series;
result.stats = lls.metrics.summarize(series, specs, wave.bitsPerSymbol);
end
