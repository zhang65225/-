# 2FSK 过零检测数字传输系统

用 MATLAB 模拟 1～4 路音频经过加性高斯白噪声信道的收发过程。发送端可切换普通 2FSK 和连续相位 2FSK（CPFSK），接收端通过统计每个码元内的电平翻转次数恢复比特。

[快速运行](#快速运行) · [工程结构](#工程结构) · [实验结果](#实验结果) · [命令行实验](#命令行实验) · [构建与复现](#构建与复现)

![四路通信仪表，显示收发波形、接收功率谱、原始与恢复音频及各通道电平](docs/figures/console.png)

图中为四路 CPFSK 演示。接收端启用带通滤波和双门限滞回检测，H/A = 0.1，E<sub>b</sub>/N<sub>0</sub> = 20 dB。截图记录了前 310 帧，完整的多路实验每次发送 501 帧。

## 快速运行

在 MATLAB R2024a 中将当前文件夹切换到仓库根目录。课程音源未随仓库分发。

- **没有音源**时运行 `buildtool core`，可验证调制、过零判决、帧同步和频谱计算。
- **有音源**时将课程文件放在 `data/AudioDataFile.mat`，执行下面两条命令。若工程旁保留了原课程资料目录，第一条命令会自动复制缺失的文件。

```matlab
buildtool prepare
radio
```

在仪表中选择 **4 路、CPFSK、接收机 D、H/A = 0.1、20 dB**，点击“启动传输”。第一路固定使用课程音频，其余各路可导入文件，留空时使用不同频率的合成音。切换监听通道，将信道从 20 dB 降到 12 dB 再调回，观察同步状态、误帧率和恢复波形。

无噪声测试请勾选“无噪声”或运行 `main(Inf)`。**0 dB 仍然有噪声**，此时 E<sub>b</sub>/N<sub>0</sub> 的线性值为 1。

<details>
<summary>Windows 启动、音源校验和可选加速</summary>

- 也可双击 [启动2FSK.cmd](启动2FSK.cmd) 启动独立的 MATLAB 会话。若找不到安装目录，设置 `MATLAB_ROOT` 指向 R2024a。
- 课程文件应包含 `160001 × 16` 的 `Aud_data`。参考文件 SHA-256 为 `D01C85804ABBAAF33FEFDD87F56005BD4DB8BF5BEF0EE3FD657A0EE3802E8C03`。
- 无声卡时取消“实时播放”，采用软件时钟。声卡模式通过 Java Sound 播放选中通道，采用 16 kHz、16 位单声道，最多预缓冲 400 ms。导入其他采样率的文件需要 Signal Processing Toolbox 的 `resample`。
- 四路演示可先运行 `buildtool native`，用已配置的 C 编译器或 Windows 64 位 MinGW GCC 编译滞回计数模块。没有编译器时可直接用 MATLAB 实现。

</details>

## 工程结构

单路实验从 [main.m](main.m) 开始，比较四组接收机用 [compare_receivers.m](compare_receivers.m)，跟踪多路收发过程看 [transmit_audio.m](transmit_audio.m) 和 [run_radio.m](run_radio.m)。

```text
.
├── radio.m                       打开或唤回通信仪表
├── main.m                        运行单路 2FSK，绘图并保存恢复音频
├── baseline_link.m               连接课程音源、调制器、信道和传统过零检测器
├── config.m                      设置基础链路的载频、判决门限和随机种子
├── radio_config.m                设置对照实验的载频、滤波频带和滞回门限
├── compare_receivers.m           输出四组误码统计、判决图和恢复音频
├── simulate_link.m               把同一份含噪波形交给四组接收机
├── transmit_audio.m              批量仿真多路传输，统计误码、误帧和耗时
├── run_radio.m                   逐帧收发，处理监听切换与实时播放
├── src/
│   ├── source/
│   │   ├── read_sources.m        读取课程数据并对齐各路音频
│   │   └── decode_pcm.m          把接收比特还原为音频样值
│   ├── modulation/
│   │   ├── fsk_tx.m              每个码元重置相位，按比特选择载频
│   │   └── cpfsk_tx.m            累加相位，使相邻码元保持相位连续
│   ├── channel/
│   │   ├── awgn_real.m           根据 Eb/N0 加入实高斯白噪声
│   │   └── bandpass_fir.m        设计 65 抽头 FIR 带通滤波器
│   ├── demodulation/
│   │   ├── zero_rx.m             统计符号变化次数，按计数门限判决
│   │   └── hysteresis_rx.m       在正负门限之间保持电平，抑制重复翻转
│   ├── multiplex/
│   │   ├── frame_layout.m        定义同步字和随路数变化的帧长
│   │   ├── frame_pack.m          按时隙写入各路数据，附加序号和校验位
│   │   ├── frame_unpack.m        校验并分离各路音频，坏帧输出静音
│   │   └── frame_crc16.m         计算 CRC-16 校验值
│   ├── synchronization/
│   │   └── frame_sync.m          搜索、验证和锁定帧头，失步后重新捕获
│   └── streaming/
│       └── modem_frame.m         保留跨帧状态，补偿滤波器的群延迟
├── gui/
│   ├── radio_console.m           管理参数、播放和通道选择
│   └── radio_scope.m             刷新波形、频谱和通道电平
├── experiments/
│   ├── run_comparison.m          比较四组接收机并扫描滞回门限
│   ├── measure_spectrum.m        估计功率谱和 99% 占用带宽
│   ├── run_spacing.m             比较不同载波频差下的带宽与误码率
│   └── run_tdm.m                 测量一至四路传输性能
├── native/crossings.c            可选的 MEX 滞回计数加速模块
├── reference/                    保存五份可复核的 CSV 参考数据
├── tests/                        验证算法、帧同步、流式收发和界面
├── docs/                         系统设计、实验记录与首页插图
├── tools/report.py               由模板、实验图和统计表生成课程报告
└── buildfile.m                   定义测试、实验、绘图和打包任务
```

## 实验结果

### 过零计数如何恢复比特

基础链路中，比特 0 和 1 每码元分别对应 2 周和 4 周载波，理想过零次数为 4 和 8。图中前八位为 `00000011`，接收端以 6 次为判决门限。无噪声时，整段 2,560,016 位未观测到误码。

<details>
<summary>查看发送比特、调制波形、过零计数和整段音频恢复结果</summary>

![无噪声条件下前八位的收发判决，以及原始和恢复音频](docs/figures/paper_Inf.png)

</details>

对照实验改用每码元 2 周和 4.5 周载波，过零次数达到 **7 次**就判为 1。下图四组接收机使用同一段含噪波形，数字表示过零次数，括号中为发送位和判决位，红叉标出误判。

![12 dB 下滤波前后波形与四组接收机逐码元过零计数](docs/figures/receivers.png)

看第 4 个码元，发送位是 0。噪声让 A 组数到 10 次过零，误判为 1。B 组经过带通滤波后只数到 4 次，判决正确。第 8 个码元又能看到另一类错误，D 组只数到 6 次，把 1 判成了 0。

### 四组接收机的误码率和恢复音质

下表采用整段课程音频、CPFSK、E<sub>b</sub>/N<sub>0</sub> = 12 dB，滞回组固定 H/A = 0.3。实验不加多路帧头或 CRC 静音处理。[查看完整数据](reference/comparison.csv)

| 接收机 | 带通滤波 | 过零检测 | 误码率 BER | 音频输出信噪比 |
|:--|:--|:--|--:|--:|
| A | 关 | 传统 | 0.552240 | −24.509 dB |
| B | 开 | 传统 | **0.001863** | 5.235 dB |
| C | 关 | 双门限滞回 | 0.251780 | −19.207 dB |
| D | 开 | 双门限滞回 | 0.007686 | **11.951 dB** |

![普通 2FSK 和 CPFSK 下四组接收机误码率随信道条件的变化](docs/figures/ber.png)

B 组误码最少，D 组恢复音频的输出信噪比最高。误码率对每一位等权计数，而 PCM 各位对样值的影响不同。曲线采用对数纵轴，零误码点保留在 CSV 中。

<details>
<summary>查看音频均方误差与输出信噪比曲线</summary>

![四组接收机的音频均方误差和输出信噪比对比](docs/figures/quality.png)

</details>

### 滞回门限如何影响判决

H 是正门限的幅度，A 是载波幅度。信号位于 −H 与 +H 之间时保持原电平，可减少噪声引起的重复翻转。门限过高又可能漏掉有效翻转。

![在 8、12、16 dB 三种条件下扫描九档滞回门限](docs/figures/threshold.png)

单独取音频首秒的 256,000 位扫描门限。看中图 12 dB 下的 D 组，H/A 从 0 调到 0.1，误码由 **496 位降到 231 位**，继续调到 0.3 时增至 1,880 位。该实验使用独立随机种子，不能直接与整段误码数比较。[查看门限扫描数据](reference/threshold.csv)

### 连续相位调制的频谱

在相同载频和等概率随机比特输入下，CPFSK 保留前一码元的结束相位。图中虚线的带外功率更低，**99% 占用带宽从 3.234 MHz 降至 1.004 MHz**。这里按累计功率计算带宽，第一零点带宽需另行读谱。[带宽数据](reference/bandwidth.csv) · [载波频差实验](reference/spacing.csv)

![相位复位 2FSK 与连续相位 CPFSK 的功率谱密度](docs/figures/spectrum.png)

### 四路音频的帧同步与回放

每帧承载各路 20 ms 音频。接收端在已知码元边界的条件下搜索 32 位同步字，通过 CRC-16 校验后锁定帧位置。四路共用一次校验，坏帧会让四路同时静音。

![一至四路的传输速率、占用带宽、静音帧数和收发计算耗时](docs/figures/tdm.png)

采用 CPFSK、D 组和 H/A = 0.1，四路有效载荷速率为 **1.024 Mbit/s**。在 12、16、20 dB 下，每次发送 501 帧，分别有 501、2、0 帧静音。20 dB 下，95% 的帧在 10.36 ms 内完成收发计算，不含界面刷新和声卡等待。[查看多路实验数据](reference/tdm.csv)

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

`compare_receivers` 复用同一份噪声。`radio` 和 `transmit_audio` 还会计算帧开销，详见[系统设计](docs/系统总体设计.md)。

## 构建与复现

| 命令 | 用途 |
|---|---|
| `buildtool prepare` | 检查课程音源的路径和矩阵维度 |
| `buildtool native` | 编译可选的 MEX 模块并逐位核对结果 |
| `buildtool core` | 无课程音源也能运行的调制、同步、频谱测试 |
| `buildtool test` | 核心、实际音源、所有通道组合、流式和隐藏界面测试 |
| `buildtool experiments` | 重算 222 行对照数据，校验全部确定性字段 |
| `buildtool figures` | 输出报告图、四组音频及仪表截图 |
| `buildtool reproduce` | 测试、批量实验、绘图、逐表核对 |
| `buildtool package` | 使用 Git 打包已提交的 HEAD 到 results/FSK-source.zip，不含音源和本机二进制 |
| `addpath tests; test_stream(true)` | 选择性使用声卡播放全零缓冲，测试硬件时钟 |

输出保存在本地 `results/`，同名实验文件会更新。`buildtool figures` 在没有本地 CSV 时使用 `reference/` 的完整参考表。若只有部分 CSV，请先执行 `buildtool experiments`。首页图片由 `results/figures/` 选取，存放在 [docs/figures](docs/figures)。

报告生成须先有全部图表和统计表，再用 Python 3（python-docx、Pillow）执行 `python tools/report.py --word`，默认查找旁边课程目录下的过零检测任务书。也可用 `--template` 指定该版原始模板路径。--word 需要 Windows 和 Word，用于更新目录、页码及 PDF。重新生成前请另存个人修改稿。

[版本与复现命令](docs/开发进度.md) · [性能对照](docs/性能对照.md) · [工程日志](docs/log_build.md) · [帧协议日志](docs/log_frames.md) · [仪表日志](docs/log_gui.md) · [实验日志](docs/log_experiments.md) · [报告日志](docs/log_report.md)
