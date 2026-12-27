function sources = makeSources(wave, runId)
% Подготовка общей известной опоры и локального потока данных на один проход

% Входные аргументы
% wave — параметры сигнала из lls.config.validate
% runId — номер прогона от 1 до 2^32 − 1

% Выходные аргументы
% sources — источники символов передатчика
%  reference — известный столбец QPSK в порядке активных поднесущих
%  referencePair — столбец отсчётов двух известных опор с префиксами для приёмника
%  dataStream — локальный поток с отдельным подпотоком на кадр

% Нулевой seed отведён для опоры, одинаковой во всех прогонах
referenceStream = RandStream('Threefry', 'Seed', 0);
referenceBits = rand(referenceStream, wave.bitsPerSymbol, 1) >= 0.5;
sources.reference = lls.ofdm.qpskModulate(referenceBits);
referenceSymbol = lls.ofdm.modulate(sources.reference, wave);
sources.referencePair = [referenceSymbol; referenceSymbol];
sources.dataStream = RandStream('Threefry', 'Seed', runId);
end
