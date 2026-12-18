# 个人常用 MATLAB 算法

整理自己科研/工程中常用的 MATLAB 算法脚本，涵盖控制器与信号分析工具。

## 目录

- [目录结构](#目录结构)
- **controllor/** — 控制器算法
  - [扩张状态观测器 (ESO)](controllor/ESO)
  - [卡尔曼滤波 (KF)](controllor/KF)
  - [模型预测控制 (MPC)](controllor/MPC)
- **tool/** — 工具
  - [FFT 频谱分析](tool/FFT_analy.m)
  - [周期性扫频 FRF 计算](tool/calc_FRF.m)
  - [周期性扫频 FRF 数据绘图脚本](tool/demo_calc_FRF.m)
  - [Simulink 扫频模型](tool/sweep_freq.slx)
  - [MAC 矩阵计算](tool/calc_MAC.m)
  - [matlab 矩阵转化为C](tool/mat_matlab2C.m)