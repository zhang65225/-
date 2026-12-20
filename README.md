# 2FSK 过零检测数字传输系统

## 从 GitHub 获取后运行

仓库只包含代码、测试和文档。请在工程根目录创建 `data` 文件夹，放入课程资料中「1 数字调制系统程序模板和数据文件」下的 `AudioDataFile.mat`。测试使用其中的 `Aud_data` 矩阵（160001 行 × 16 列）。首次执行 main 会自动创建音频输出目录。

## 第一阶段验证

在 MATLAB 中将当前目录切换到本工程，执行 `r = main;`。默认无噪声，绘制前 8 个码元及全段音频，写入 results/audio/received.wav。执行 `sound(0.25*r.audio,16000)` 可试听。每次运行 main 会更新同名文件。

执行 `r = main(12);` 测试 12 dB 的 Eb/N0。Inf 表示无噪声。运行 `addpath tests; test_stage1` 验证基础链路。第一阶段按块计算，尚未实现实时播放和 TDM。首选 MATLAB R2024a，使用基础 MATLAB 函数。

数据为老师的 AudioDataFile.mat 副本。config.m 集中配置参数。设计、需求、阶段进度和验证结果见 docs。
