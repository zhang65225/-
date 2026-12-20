function c = config()
% CONFIG 返回单路未组帧链路的参数。fa、Fs 和 f 的单位为 Hz，Rb 为 bit/s。
% 第一阶段没有组帧开销，一个二进制码元携带一比特。
c.fa = 16000;
c.Rb = 16*c.fa;
% N 是每码元波形采样点数，不能与每个音频样值的 16 个编码位混淆。
c.N = 32;
c.Fs = c.Rb*c.N;
c.f = [2 4]*c.Rb;
% 两频率每码元分别振荡 2、4 周期，过零数为 4、8。修改频率需重新核对门限。
c.threshold = 6;
% block 按音频样值计，320 个样值即 20 ms，末块不补零。
c.block = 320;
c.seed = 42;
end
