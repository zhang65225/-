function x = fsk_tx(bits,c)
% 两载波在码元内分别完成 2 和 4 周期，按比特选择列。
% 从采样间隔中点取样，避免浮点舍入使恰好为零的点符号不定。
t = ((0:c.N-1)'+0.5)/c.Fs;
tones = cos(2*pi*t*c.f);
x = tones(:,1+double(bits));
end
