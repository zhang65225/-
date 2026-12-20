function c = config()
% 第一阶段没有组帧开销，一个二进制码元携带一比特。
c.fa = 16000;
c.Rb = 16*c.fa;
c.N = 32;
c.Fs = c.Rb*c.N;
c.f = [2 4]*c.Rb;
c.threshold = 6;
c.block = 320;
c.seed = 42;
end
