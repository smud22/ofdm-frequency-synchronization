function series = sweepWindows(cfg, runIds, snrGrid, windows)
% Сбор измерений и метрик по независимым проходам для настройки окон Rx1 и Rx3

% Входные аргументы
% cfg — параметры сценария в формате lls.config.baseline()
% runIds — вектор разных номеров прогонов от 1
% snrGrid — вектор различных уровней SNR, дБ
% windows — различные целые длины окон от 1, в оценках Moose

% Выходные аргументы
% series — результаты для последующего выбора окон
%  cfg, runIds, snrGrid, windows — условия эксперимента и порядок измерений
%  runs — таблица lls.windowPass по всем проходам
%  raw — массив измерений lls.windowPass в порядке runIds

series.cfg = cfg;
series.runIds = runIds(:).';
series.snrGrid = snrGrid(:).';
series.windows = sort(windows(:).');
rows = cell(numel(runIds), 1);
raw = cell(numel(runIds), 1);
for r = 1:numel(runIds)
    [rows{r}, raw{r}] = lls.windowPass(cfg, runIds(r), series.snrGrid, series.windows);
end
series.runs = vertcat(rows{:});
series.raw = [raw{:}];
end
