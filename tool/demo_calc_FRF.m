clear; clc;

%% 1. 读取数据
scriptDir = fileparts(mfilename('fullpath'));
if isempty(scriptDir), scriptDir = pwd; end
dataFile = fullfile(scriptDir, 'data.csv');   % 同目录下的数据文件，按实际修改
colTime  = 1;            % 时间列
colU     = 2;            % 输入(激励)信号列
colY     = 3;            % 输出(响应)信号列

data = readtable(dataFile);
t = table2array(data(:, colTime));   % 时间 [s]
u = table2array(data(:, colU));      % 输入
y = table2array(data(:, colY));      % 输出

%% 2. 参数
fs = 1 / mean(diff(t));   % 采样率 [Hz]
T  = 1;                   % 周期扫频的周期 [s]
fMin = 0;                 % FRF 频率范围下限 [Hz]
fMax = 200;                % FRF 频率范围上限 [Hz]

%% 3. 计算 FRF
[H, f, coh, info] = calc_FRF(u, y, fs, T);

%% 4. 绘图（只显示设定频率范围内、输入有有效激励的频点）
mask = info.Suu > 0.01 * max(info.Suu);
mask = mask & (f >= fMin) & (f <= fMax);

figure('Name', 'FRF', 'Color', 'w');

subplot(3,1,1);
plot(f(mask), 20*log10(abs(H(mask))), 'b.-', 'LineWidth', 1.2);
xlabel('频率 [Hz]'); ylabel('幅值 [dB]');
title('频响函数 FRF'); grid on; xlim([fMin fMax]);

subplot(3,1,2);
plot(f(mask), unwrap(angle(H(mask)))*180/pi, 'b.-', 'LineWidth', 1.2);
xlabel('频率 [Hz]'); ylabel('相位 [deg]');
grid on; xlim([fMin fMax]);

subplot(3,1,3);
plot(f(mask), coh(mask), 'k.-');
xlabel('频率 [Hz]'); ylabel('\gamma^2');
title('相干函数'); ylim([0 1.05]); grid on; xlim([fMin fMax]);
