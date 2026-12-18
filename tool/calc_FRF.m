function [H, f, coh, info] = calc_FRF(u, y, fs, T, varargin)
%CALC_FRF 周期信号（周期扫频/多正弦/步进正弦）的频响函数 (FRF) 计算
%
%   [H, f, coh, info] = calc_FRF(u, y, fs, T, Name, Value, ...)
%
%   对周期性激励（如周期扫频）的稳态记录，利用一个周期内各谐波点的
%   FFT 比值来估计频响函数 H(f) = Y(f)/U(f)。由于周期信号的频谱是阶次
%   离散的，一个周期内不会产生泄漏；当记录包含多个完整周期时，默认采用
%   H1 估计并在各周期之间做平均，以抑制噪声并给出相干函数 gamma^2。
%
%   输入:
%     u   - 输入(激励)信号，列/行向量
%     y   - 输出(响应)信号，与 u 等长
%     fs  - 采样频率 [Hz]
%     T   - 周期信号的周期 [s]，需满足 T*fs 为整数
%
%   名称-值参数:
%     'TransientPeriods'  起始丢弃的瞬态周期数(等待稳态)，默认 0
%     'NumPeriods'        参与计算的周期数，默认用尽剩余全部完整周期
%     'Detrend'           是否对信号去均值/去趋势，默认 true
%     'Estimator'         估计器: 'H1'(默认) | 'H2' | 'Ratio'
%                         H1 抑制输出端噪声, H2 抑制输入端噪声,
%                         Ratio 为直接 Y/U (仅建议单周期无噪声时使用)
%     'MinExcitation'     输入谱相对幅值门限(0~1)，低于此的频点 H 置 NaN，
%                         默认 0 (不屏蔽)
%
%   输出:
%     H    - 单边频响函数(复数)，长度 floor(N_period/2)+1
%     f    - 对应频率向量 [Hz]
%     coh  - 相干函数 gamma^2 (多周期平均时有意义；单周期恒为 1)
%     info - 结构体：平均谱 Suu/Syy/Syu、平均输入输出谱 U/Y、
%            每周期点数 N_period、使用的周期数 N_use 等
%

%% 参数解析
p = inputParser;
p.FunctionName = mfilename;
addRequired(p, 'u',  @(x) isnumeric(x) && isvector(x));
addRequired(p, 'y',  @(x) isnumeric(x) && isvector(x));
addRequired(p, 'fs', @(x) isnumeric(x) && isscalar(x) && x > 0);
addRequired(p, 'T',  @(x) isnumeric(x) && isscalar(x) && x > 0);
addParameter(p, 'TransientPeriods', 0,   @(x) isnumeric(x) && isscalar(x) && x >= 0);
addParameter(p, 'NumPeriods',       inf, @(x) isnumeric(x) && isscalar(x) && x > 0);
addParameter(p, 'Detrend',          true, ...
  @(x) islogical(x) || (isnumeric(x) && isscalar(x)));
addParameter(p, 'Estimator',        'H1', @(x) ischar(x) || isstring(x));
addParameter(p, 'MinExcitation',    0, ...
  @(x) isnumeric(x) && isscalar(x) && x >= 0 && x < 1);
parse(p, u, y, fs, T, varargin{:});
opt = p.Results;

u  = double(u(:));
y  = double(y(:));
fs = double(fs);
T  = double(T);

if numel(u) ~= numel(y)
  error('calc_FRF:SizeMismatch', ...
    '输入信号 u 与输出信号 y 长度必须一致 (u:%d, y:%d)。', numel(u), numel(y));
end

%% 每周期采样点数检查
N_period_f = T * fs;
N_period   = round(N_period_f);
if N_period < 4
  error('calc_FRF:BadPeriod', ...
    '每周期采样点数 T*fs=%.3f 太小 (至少需要 4 点)。', N_period_f);
end
if abs(N_period_f - N_period) > 1e-6 * max(1, N_period)
  warning('calc_FRF:NonIntegerPeriod', ...
    'T*fs=%.6f 不是整数，已取整为 %d 点；建议令采样率为周期的整数倍。', ...
    N_period_f, N_period);
end

N_total = numel(u);
N_avail = floor(N_total / N_period);
if N_avail < 1
  error('calc_FRF:TooShort', ...
    '信号长度 %d 不足一个完整周期 (需要 %d 点)。', N_total, N_period);
end

%% 瞬态周期与使用周期数
nTrans = round(opt.TransientPeriods);
if nTrans >= N_avail
  error('calc_FRF:TransientTooLarge', ...
    'TransientPeriods=%d 过大，可用完整周期数仅为 %d。', nTrans, N_avail);
end
nRemain = N_avail - nTrans;
nUse = nRemain;
if isfinite(opt.NumPeriods)
  nUse = min(nRemain, round(opt.NumPeriods));
end
nUse = max(nUse, 1);

%% 截取用于分析的数据段
i0 = nTrans * N_period + 1;
i1 = (nTrans + nUse) * N_period;
u_seg = u(i0:i1);
y_seg = y(i0:i1);

if opt.Detrend
  u_seg = detrend(u_seg);
  y_seg = detrend(y_seg);
end

%% 分周期并做 FFT（列 = 周期）
U  = reshape(u_seg, N_period, nUse);
Y  = reshape(y_seg, N_period, nUse);
Uf = fft(U, N_period, 1);
Yf = fft(Y, N_period, 1);

% 单边频率点
nSide = floor(N_period / 2) + 1;
idx   = 1:nSide;

%% 平均谱
Suu = mean(abs(Uf(idx, :)).^2, 2);                % 输入自谱
Syy = mean(abs(Yf(idx, :)).^2, 2);                % 输出自谱
Syu = mean(Yf(idx, :) .* conj(Uf(idx, :)), 2);    % 互谱 S_yu

%% 频响函数估计
est = upper(char(opt.Estimator));
switch est
  case 'H1'
    H = Syu ./ Suu;
  case 'H2'
    H = Syy ./ conj(Syu);
  case {'RATIO', 'H'}
    Uavg = mean(Uf(idx, :), 2);
    Yavg = mean(Yf(idx, :), 2);
    H    = Yavg ./ Uavg;
  otherwise
    error('calc_FRF:BadEstimator', ...
      '未知估计器 "%s"，可选 H1 / H2 / Ratio。', opt.Estimator);
end

%% 相干函数
coh = abs(Syu).^2 ./ (Suu .* Syy);
coh = min(max(coh, 0), 1);

%% 频率向量
f = (0:nSide-1).' * fs / N_period;

%% 低激励频点屏蔽
if opt.MinExcitation > 0
  Uamp = sqrt(Suu);
  thr  = opt.MinExcitation * max(Uamp);
  H(Uamp < thr) = NaN;
end

%% 输出信息
info = struct();
info.f           = f;
info.fs          = fs;
info.T           = T;
info.N_period    = N_period;
info.N_use       = nUse;
info.N_transient = nTrans;
info.estimator   = est;
info.Suu         = Suu;
info.Syy         = Syy;
info.Syu         = Syu;
info.coh         = coh;
info.U           = mean(Uf(idx, :), 2);
info.Y           = mean(Yf(idx, :), 2);
end
