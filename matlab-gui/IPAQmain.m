function IPAQmain()
%% Stage 4: Real-Time Power Quality & Harmonics Dashboard (MATLAB R2018a)
clc;

% --- USER SETTINGS ---
PORT = 'COM17';
BAUD = 115200;
NUM_SAMPLES = 80;
phaseOffsetDeg = 0.0;       % Calibrate with 100 W resistive bulb (set so Phi ~ 0 deg)

% --- COLOR PALETTE (Dark Oscilloscope Theme) ---
cBg      = [0.07 0.08 0.11];
cCard    = [0.12 0.14 0.19];
cBorder  = [0.22 0.26 0.34];
cText    = [0.93 0.95 0.98];
cMuted   = [0.60 0.65 0.74];
cVolt    = [0.00 0.85 1.00];   % Cyan
cCurr    = [1.00 0.72 0.15];   % Amber
cActive  = [0.18 0.85 0.52];   % Emerald Green (P)
cReact   = [0.98 0.35 0.55];   % Coral Pink (Q)
cHarm    = [0.46 0.54 0.98];   % Indigo (Harmonics)

% --- SERIAL SETUP (R2018a + ESP32 DTR/RTS Fix) ---
oldPorts = instrfind('Port', PORT);
if ~isempty(oldPorts)
    fclose(oldPorts);
    delete(oldPorts);
end

s = serial(PORT, 'BaudRate', BAUD, 'Terminator', 'LF', 'Timeout', 5, 'InputBufferSize', 8192);
s.DataTerminalReady = 'off';
s.RequestToSend = 'off';
fopen(s);
cleanupObj = onCleanup(@() cleanupSerial(s));
flushinput(s);

% --- MAIN FIGURE WINDOW ---
fig = figure('Name', 'ESP32 Real-Time Power Quality Analyzer', ...
    'NumberTitle', 'off', ...
    'Color', cBg, ...
    'MenuBar', 'none', ...
    'ToolBar', 'figure', ...
    'Units', 'normalized', ...
    'Position', [0.06 0.08 0.88 0.82]);

% Header Banner
uicontrol(fig, 'Style', 'text', 'Units', 'normalized', ...
    'Position', [0.03 0.945 0.65 0.04], ...
    'String', 'REAL-TIME AC POWER QUALITY & HARMONICS ANALYZER', ...
    'ForegroundColor', cText, 'BackgroundColor', cBg, ...
    'FontName', 'Segoe UI', 'FontSize', 13, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'left');

uicontrol(fig, 'Style', 'text', 'Units', 'normalized', ...
    'Position', [0.70 0.945 0.27 0.035], ...
    'String', sprintf('LIVE  |  %s @ %d baud', PORT, BAUD), ...
    'ForegroundColor', cActive, 'BackgroundColor', cBg, ...
    'FontName', 'Consolas', 'FontSize', 10, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'right');

% --- TOP KPI CARDS (6 Digital Readouts) ---
kpiTitles = {'VOLTAGE (RMS)', 'CURRENT (RMS)', 'ACTIVE POWER (P)', ...
             'REACTIVE POWER (Q)', 'APPARENT POWER (S)', 'POWER FACTOR'};
kpiColors = {cVolt, cCurr, cActive, cReact, cText, cActive};
hKpiVal   = gobjects(1, 6);

cardW = 0.148;
gapW  = 0.0104;
for idx = 1:6
    xPos = 0.03 + (idx - 1) * (cardW + gapW);
    uipanel(fig, 'Units', 'normalized', 'Position', [xPos 0.835 cardW 0.10], ...
        'BackgroundColor', cCard, 'BorderType', 'line', 'HighlightColor', cBorder);

    uicontrol(fig, 'Style', 'text', 'Units', 'normalized', ...
        'Position', [xPos + 0.006, 0.902, cardW - 0.012, 0.025], ...
        'String', kpiTitles{idx}, 'ForegroundColor', cMuted, 'BackgroundColor', cCard, ...
        'FontName', 'Segoe UI', 'FontSize', 8, 'FontWeight', 'bold');

    hKpiVal(idx) = uicontrol(fig, 'Style', 'text', 'Units', 'normalized', ...
        'Position', [xPos + 0.006, 0.845, cardW - 0.012, 0.052], ...
        'String', '--', 'ForegroundColor', kpiColors{idx}, 'BackgroundColor', cCard, ...
        'FontName', 'Consolas', 'FontSize', 13, 'FontWeight', 'bold');
end

tInitMs = (0:NUM_SAMPLES-1)' * 0.5;   % 0 to 39.5 ms
zInit   = zeros(NUM_SAMPLES, 1);

% --- PANEL 1 (TOP-LEFT): VOLTAGE & CURRENT WAVEFORMS ---
axWave = axes('Parent', fig, 'Position', [0.065 0.47 0.39 0.31], ...
    'Color', cCard, 'XColor', cMuted, 'YColor', cVolt, 'Box', 'on', 'FontSize', 8.5);
grid(axWave, 'on');
set(axWave, 'GridColor', [0.3 0.35 0.42], 'GridAlpha', 0.35);
title(axWave, 'Voltage & Current Waveforms (50 Hz, 2 Cycles)', 'Color', cText, 'FontSize', 10);
xlabel(axWave, 'Time (ms)', 'Color', cMuted);

yyaxis(axWave, 'left');
hVoltLine = plot(axWave, tInitMs, zInit, 'Color', cVolt, 'LineWidth', 1.8);
ylabel(axWave, 'Voltage (V)', 'Color', cVolt);
ylim(axWave, [-350 350]);
xlim(axWave, [0 40]);

yyaxis(axWave, 'right');
axWave.YColor = cCurr;
hCurrLine = plot(axWave, tInitMs, zInit, 'Color', cCurr, 'LineWidth', 1.8);
ylabel(axWave, 'Current (A)', 'Color', cCurr);
ylim(axWave, [-2 2]);
legend(axWave, [hVoltLine, hCurrLine], {'Voltage (V)', 'Current (A)'}, ...
    'TextColor', cText, 'Color', cBg, 'EdgeColor', cBorder, 'Location', 'northeast');

% --- PANEL 2 (TOP-RIGHT): CURRENT HARMONIC SPECTRUM ---
harmOrders = 1:15;
harmBins   = harmOrders * 2 + 1;

axHarm = axes('Parent', fig, 'Position', [0.545 0.47 0.415 0.31], ...
    'Color', cCard, 'XColor', cMuted, 'YColor', cMuted, 'Box', 'on', 'FontSize', 8.5);
hold(axHarm, 'on'); grid(axHarm, 'on');
set(axHarm, 'GridColor', [0.3 0.35 0.42], 'GridAlpha', 0.35);
hHarmBar = bar(axHarm, harmOrders, zeros(1, 15), 0.62, ...
    'FaceColor', cHarm, 'EdgeColor', 'none');
title(axHarm, 'Current Harmonic Spectrum (Orders 1 - 15)', 'Color', cText, 'FontSize', 10);
xlabel(axHarm, 'Harmonic Order (h x 50 Hz)', 'Color', cMuted);
ylabel(axHarm, 'Magnitude (% of Fundamental)', 'Color', cMuted);
xlim(axHarm, [0.3 15.7]);
ylim(axHarm, [0 110]);
set(axHarm, 'XTick', 1:15);

hThdText = text(axHarm, 15.2, 98, 'THD_I: 0.0%', 'Color', cCurr, ...
    'FontName', 'Consolas', 'FontSize', 9.5, 'FontWeight', 'bold', ...
    'HorizontalAlignment', 'right');

% --- PANEL 3 (BOTTOM-LEFT): POWER TRIANGLE (P, Q, S) ---
axTri = axes('Parent', fig, 'Position', [0.065 0.08 0.39 0.31], ...
    'Color', cCard, 'XColor', cMuted, 'YColor', cMuted, 'Box', 'on', 'FontSize', 8.5);
hold(axTri, 'on'); grid(axTri, 'on');
set(axTri, 'GridColor', [0.3 0.35 0.42], 'GridAlpha', 0.35);
line(axTri, [-5000 5000], [0 0], 'Color', [0.35 0.4 0.48], 'LineStyle', ':');

hTriPatch = patch(axTri, [0 0 0], [0 0 0], cActive, ...
    'FaceAlpha', 0.14, 'EdgeColor', 'none');
hVecP = line(axTri, [0 0], [0 0], 'Color', cActive, 'LineWidth', 2.4);
hVecQ = line(axTri, [0 0], [0 0], 'Color', cReact,  'LineWidth', 2.4);
hVecS = line(axTri, [0 0], [0 0], 'Color', cText,   'LineWidth', 2.4);

hTxtP   = text(axTri, 0, 0, 'P', 'Color', cActive, 'FontName', 'Consolas', 'FontSize', 8.5, 'FontWeight', 'bold');
hTxtQ   = text(axTri, 0, 0, 'Q', 'Color', cReact,  'FontName', 'Consolas', 'FontSize', 8.5, 'FontWeight', 'bold');
hTxtS   = text(axTri, 0, 0, 'S', 'Color', cText,   'FontName', 'Consolas', 'FontSize', 8.5, 'FontWeight', 'bold');
hTxtPhi = text(axTri, 0.04, 0.90, 'Phase Angle: 0.0 deg', 'Units', 'normalized', ...
    'Color', cMuted, 'FontName', 'Consolas', 'FontSize', 9);

title(axTri, 'Real-Time Power Triangle (P - Q - S)', 'Color', cText, 'FontSize', 10);
xlabel(axTri, 'Active Power P (W)', 'Color', cActive);
ylabel(axTri, 'Reactive Power Q (VAR)', 'Color', cReact);
xlim(axTri, [-10 120]);
ylim(axTri, [-60 60]);

% --- PANEL 4 (BOTTOM-RIGHT): INSTANTANEOUS POWER p(t) = v(t)*i(t) ---
axPwr = axes('Parent', fig, 'Position', [0.545 0.08 0.415 0.31], ...
    'Color', cCard, 'XColor', cMuted, 'YColor', cMuted, 'Box', 'on', 'FontSize', 8.5);
hold(axPwr, 'on'); grid(axPwr, 'on');
set(axPwr, 'GridColor', [0.3 0.35 0.42], 'GridAlpha', 0.35);
line(axPwr, [0 40], [0 0], 'Color', [0.35 0.4 0.48], 'LineStyle', ':');

hInstPwr = plot(axPwr, tInitMs, zInit, 'Color', [0.30 0.90 0.75], 'LineWidth', 1.7);
hAvgPwr  = line(axPwr, [0 40], [0 0], 'Color', cCurr, 'LineStyle', '--', 'LineWidth', 1.5);
title(axPwr, 'Instantaneous Power p(t) & Average Active Power P', 'Color', cText, 'FontSize', 10);
xlabel(axPwr, 'Time (ms)', 'Color', cMuted);
ylabel(axPwr, 'Power (W)', 'Color', cMuted);
xlim(axPwr, [0 40]);
ylim(axPwr, [-50 250]);
legend(axPwr, [hInstPwr, hAvgPwr], {'p(t) = v(t) x i(t)', 'Average P (W)'}, ...
    'TextColor', cText, 'Color', cBg, 'EdgeColor', cBorder, 'Location', 'northeast');

% --- REAL-TIME ACQUISITION & RENDER LOOP ---
while ishandle(fig)
    if s.BytesAvailable > 4096
        flushinput(s);
    end

    rawLine = fgetl(s);
    if ~ishandle(fig), break; end
    if ~ischar(rawLine) || ~strcmp(strtrim(rawLine), 'START')
        continue;
    end

    data = zeros(NUM_SAMPLES, 3);
    validFrame = true;
    for k = 1:NUM_SAMPLES
        rowStr = fgetl(s);
        if ~ischar(rowStr)
            validFrame = false;
            break;
        end
        vals = str2double(strsplit(strtrim(rowStr), ','));
        if numel(vals) ~= 3 || any(isnan(vals))
            validFrame = false;
            break;
        end
        data(k, :) = vals;
    end

    endLine = fgetl(s);
    if ~ishandle(fig), break; end
    if ~validFrame || ~ischar(endLine) || ~strcmp(strtrim(endLine), 'END')
        continue;
    end

    % Extract vectors
    tMs   = data(:, 1) * 1000;
    v     = data(:, 2);
    i     = data(:, 3);
    pInst = v .* i;

    % Time-domain power metrics
    vRms = sqrt(mean(v.^2));
    iRms = sqrt(mean(i.^2));
    P    = mean(pInst);
    S    = vRms * iRms;

    if S > 0.05
        PF = max(-1, min(1, P / S));
    else
        PF = 0;
    end

    % FFT & Harmonics
    V_fft  = fft(v);
    I_fft  = fft(i);
    I_mag  = abs(I_fft(1:NUM_SAMPLES/2 + 1)) * (2 / NUM_SAMPLES);
    I_harm = I_mag(harmBins);

    if I_harm(1) > 1e-4
        harmPct = (I_harm / I_harm(1)) * 100;
        THD_I   = (sqrt(sum(I_harm(2:end).^2)) / I_harm(1)) * 100;
    else
        harmPct = zeros(1, 15);
        THD_I   = 0;
    end

    % Fundamental phase & Reactive Power sign (+ = Lagging, - = Leading)
    rawPhiRad = angle(V_fft(3)) - angle(I_fft(3));
    phiRad    = atan2(sin(rawPhiRad), cos(rawPhiRad)) - (phaseOffsetDeg * pi / 180);
    phiDeg    = phiRad * 180 / pi;
    Q_mag     = sqrt(max(0, S^2 - P^2));

    if sin(phiRad) >= 0
        Q = Q_mag;
        pfTag = 'LAG';
    else
        Q = -Q_mag;
        pfTag = 'LEAD';
    end
    if PF > 0.995
        pfTag = 'UNITY';
    end

    % --- UPDATE KPI CARDS ---
    set(hKpiVal(1), 'String', sprintf('%.1f V', vRms));
    set(hKpiVal(2), 'String', sprintf('%.3f A', iRms));
    set(hKpiVal(3), 'String', sprintf('%.1f W', P));
    set(hKpiVal(4), 'String', sprintf('%.1f VAR', Q));
    set(hKpiVal(5), 'String', sprintf('%.1f VA', S));
    set(hKpiVal(6), 'String', sprintf('%.3f %s', PF, pfTag));

    % --- UPDATE WAVEFORMS ---
    set(hVoltLine, 'XData', tMs, 'YData', v);
    set(hCurrLine, 'XData', tMs, 'YData', i);
    yyaxis(axWave, 'left');
    maxV = max(15, max(abs(v)) * 1.2);
    ylim(axWave, [-maxV, maxV]);
    yyaxis(axWave, 'right');
    maxI = max(0.3, max(abs(i)) * 1.25);
    ylim(axWave, [-maxI, maxI]);

    % --- UPDATE HARMONICS ---
    set(hHarmBar, 'YData', harmPct);
    set(hThdText, 'String', sprintf('THD_I: %.1f%%', THD_I));

    % --- UPDATE POWER TRIANGLE ---
    set(hTriPatch, 'XData', [0, P, P], 'YData', [0, 0, Q]);
    set(hVecP, 'XData', [0, P], 'YData', [0, 0]);
    set(hVecQ, 'XData', [P, P], 'YData', [0, Q]);
    set(hVecS, 'XData', [0, P], 'YData', [0, Q]);

    span = max([20, abs(P) * 1.35, abs(Q) * 1.35]);
    xlim(axTri, [-0.12 * span, span]);
    ylim(axTri, [-0.75 * span, 0.75 * span]);

    set(hTxtP, 'Position', [P * 0.5, -0.06 * span, 0], 'String', sprintf('P=%.1fW', P));
    set(hTxtQ, 'Position', [P + 0.03 * span, Q * 0.5, 0], 'String', sprintf('Q=%.1f', Q));
    set(hTxtS, 'Position', [P * 0.42, Q * 0.55 + 0.06 * span, 0], 'String', sprintf('S=%.1fVA', S));
    set(hTxtPhi, 'String', sprintf('Phase Angle: %+.1f deg (%s)', phiDeg, pfTag));

    % --- UPDATE INSTANTANEOUS POWER ---
    set(hInstPwr, 'XData', tMs, 'YData', pInst);
    set(hAvgPwr,  'YData', [P, P]);
    pMin = min(-10, min(pInst) * 1.2);
    pMax = max(30,  max(pInst) * 1.2);
    ylim(axPwr, [pMin, pMax]);

    drawnow limitrate;
end
end

function cleanupSerial(s)
    if isvalid(s)
        if strcmp(s.Status, 'open')
            fclose(s);
        end
        delete(s);
    end
end
% === END OF FILE ===