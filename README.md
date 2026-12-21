# 2FSK 过零检测数字传输系统

在 MATLAB R2024a 中将当前文件夹设为本仓库根目录。已配置好的电脑直接运行 `radio`。首路是老师指定的 PCM，其余三路可导入音频或留空使用不同频率的合成音。

## 初次运行

1. 将老师给的 `AudioDataFile.mat` 放在 `data/`。若原课程资料仍在工程旁边，运行 `buildtool prepare` 会自动复制缺失文件，不覆盖已有文件。SHA-256 为 `D01C85804ABBAAF33FEFDD87F56005BD4DB8BF5BEF0EE3FD657A0EE3802E8C03`。
2. 运行 `buildtool test` 进行无声回归。建议四路演示前运行 `buildtool native`。这会用已配置的 C 编译器或 Windows 64 位 MinGW GCC 加速滞回计数。缺少编译器可以跳过，程序自动走 MATLAB 版本。
3. 运行 `buildtool figures` 生成实验图。没有 CSV 时使用仓库 reference 内的完整参考表，缺少部分 CSV 时先执行 `buildtool experiments`。运行 `radio` 进入仪表。
4. 推荐选择四路、CPFSK、D、H/A = 0.1、20 dB，点启动传输。试着切换监听通道，降至 12 dB，再调回 20 dB。无噪声请勾选“无噪声”。0 dB 表示强噪声。整帧校验失败时所有通道同时静音，界面仍统计错误。
5. 无声卡时取消实时播放，使用软件时钟。声卡模式以 16 kHz、16 位单声道播放选中通道，预缓冲最多 400 ms。导入其他采样率需 Signal Processing Toolbox 的 resample。工程使用 MATLAB 桌面图形和 Java Sound。测试平台为 Windows 上的 MATLAB R2024a。

## 命令行实验

```matlab
r = main(Inf);                        % 基础链路，原始 2/4 周期参考
q = compare_receivers(12,'cpfsk');     % 单路未组帧，默认 H/A=0.3
c = radio_config(); c.H = .1; c.seed = 101;
u = simulate_link(12,'cpfsk',c);       % 改门限，观察 u.ber 和 u.audio
o.files = {'','',''}; o.db = 20;       % 首路固定，其余合成或填入文件路径
o.mode = 'cpfsk'; o.group = 4; o.H = .1;
m = transmit_audio(o);                % 含组帧、检错及解复用
o.play = false; s = run_radio(o);      % 运行中可用 control 和 display 回调
```

A 为传统过零，B 为滤波加传统过零，C 为滞回过零，D 为滤波加滞回。比较同一批噪声请用 compare_receivers。主界面使用带帧开销的实时链路，两者统计口径见 [系统设计](docs/系统总体设计.md)。

## 构建与复现

| 命令 | 用途 |
|---|---|
| `buildtool core` | 无课程音源也能运行的调制、同步、频谱测试 |
| `buildtool test` | 核心、实际音源、所有通道组合、流式和隐藏界面测试 |
| `buildtool experiments` | 重算 222 行对照数据，校验全部确定性字段 |
| `buildtool figures` | 输出报告图、四组音频及仪表截图 |
| `buildtool reproduce` | 测试、批量实验、绘图、逐表核对 |
| `buildtool package` | 使用 Git 打包已提交的 HEAD 到 results/FSK-source.zip，不含音源和本机二进制 |
| `addpath tests; test_stream(true)` | 选择性使用声卡播放全零缓冲，测试硬件时钟 |

输出在 `results/`，同名实验文件会更新。报告生成须先有全部图表和统计表，再用 Python 3（python-docx、Pillow）执行 `python tools/report.py --word`，默认查找旁边课程目录下的过零检测任务书。也可用 `--template` 指定该版原始模板路径。--word 需要 Windows 和 Word，用于更新目录、页码及 PDF。重新生成前请另存个人修改稿。

[版本与复现命令](docs/开发进度.md) · [性能对照](docs/性能对照.md) · [工程日志](docs/log_build.md) · [帧协议日志](docs/log_frames.md) · [仪表日志](docs/log_gui.md) · [实验日志](docs/log_experiments.md) · [报告日志](docs/log_report.md)
