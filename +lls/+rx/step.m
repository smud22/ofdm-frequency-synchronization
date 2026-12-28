function [out, state] = step(input, spec, state)
% Обработка одного последовательного OFDM-кадра в режиме Rx1, Rx2 или Rx3

% Входные аргументы
% input — доступные приёмнику данные кадра
%  rx — столбец принятых отсчётов с опорной парой и префиксами
%  frame — разметка кадра из lls.schedule.frame
%  referencePair — столбец отсчётов известной опорной пары с префиксами
%  obs — наблюдения lls.nav.observe на отсчётах кадра, нужны только Rx2 и Rx3
% spec — один элемент lls.rx.specs с режимом и параметрами приёмника
% state — состояние этого приёмника после предыдущего кадра, [] в начале прохода

% Выходные аргументы
% out — решения и диагностические величины приёмника
%  bits — логический столбец восстановленных информационных битов
%  data — матрица QPSK, строки по активным частотам, столбцы по символам данных
%  cfoHz — столбец полной применяемой частотной поправки по отсчётам, Гц
%  phaseRad — столбец развёрнутых фаз частотной поправки без фазовых коррекций, рад
%  endPhaseRad — фаза той же поправки на правой границе кадра, рад
%  geoHz — столбец геометрической части поправки, Гц
%  rawHz — оценка Moose за кадр, Гц, NaN для Rx2 или нулевой корреляции
%  signalHz — удерживаемая частота по сигналу после пары, Гц
%  sync — диагностика lls.rx.synchronize после возможного снятия геометрии
% state — состояние для следующего вызова
%  mode — режим приёмника
%  initialRangeM — дальность по навигации в начале прохода, м, для Rx1 не используется
%  sync — история, удерживаемая частота и накопитель из lls.rx.synchronize

frame = input.frame;
useGeo = spec.mode ~= "signal";
useMoose = spec.mode ~= "geometry";
if isempty(state)
    if ~ismember(spec.mode, ["signal" "geometry" "hybrid"])
        error('Неизвестный режим приёмника.');
    end
    state = struct();
    state.mode = spec.mode;
    state.initialRangeM = NaN;
    if useGeo
        dx = input.obs.xM(1) - spec.site.xM;
        dy = input.obs.yM(1) - spec.site.yM;
        state.initialRangeM = hypot(dx, dy);
    end
    % Rx2 использует только фазовую часть состояния, его история остаётся пустой
    W = 1;
    if useMoose
        W = spec.W;
    end
    state.sync = lls.rx.initSync(spec.fsHz, W);
end
wrongWindow = useMoose && state.sync.W ~= spec.W;
if state.mode ~= spec.mode || wrongWindow || state.sync.nextSample ~= frame.firstSample
    error('Нужно состояние выбранного приёмника к началу этого кадра.');
end

rx = input.rx;
if useGeo
    geo = lls.rx.exactGeometry(spec.site, input.obs, spec.wave.fcHz, state.initialRangeM);
    rx = rx .* geo.rotation;
    out.geoHz = geo.freqHz;
    geoPhase = geo.phaseRad;
    % Продолжаем наблюдаемое движение на один такт до правой границы кадра
    edge.vxMps = input.obs.vxMps(end);
    edge.vyMps = input.obs.vyMps(end);
    edge.xM = input.obs.xM(end) + edge.vxMps / spec.fsHz;
    edge.yM = input.obs.yM(end) + edge.vyMps / spec.fsHz;
    geoEnd = lls.rx.exactGeometry(spec.site, edge, spec.wave.fcHz, state.initialRangeM);
    geoEndRad = geoEnd.phaseRad;
else
    out.geoHz = zeros(frame.numSamples, 1);
    geoPhase = 0;
    geoEndRad = 0;
end

% На вход Moose подаём пару до снятия удерживаемой частоты по сигналу
B = frame.firstDataSample - frame.firstSample;
out.rawHz = NaN;
if useMoose
    out.rawHz = lls.rx.moose(rx(1:B), spec.wave, spec.fsHz);
end
oldHz = state.sync.freqHz;
ref = input.referencePair;
[corrected, state.sync, out.sync, phase] = lls.rx.synchronize(rx, frame, ref, out.rawHz, state.sync);
[out.bits, out.data] = lls.ofdm.receive(corrected, frame, spec.wave);

% На опорах действует старая частота, на данных новая, геометрия меняется непрерывно
out.signalHz = state.sync.freqHz;
out.cfoHz = out.geoHz;
out.cfoHz(1:B) = out.cfoHz(1:B) + oldHz;
out.cfoHz(B+1:end) = out.cfoHz(B+1:end) + out.signalHz;
out.phaseRad = geoPhase + phase;
out.endPhaseRad = geoEndRad + state.sync.phaseRad;
end
