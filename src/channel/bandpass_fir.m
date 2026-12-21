function b = bandpass_fir(c)
% 两个理想低通相减并乘汉明窗。长度 2N+1，群延迟恰为一个码元。
% 手动处理 sinc 在原点的极限，不依赖信号处理工具箱。
m = -c.N:c.N;
f = c.band(:)/c.Fs;
p = zeros(2,numel(m));
u = m(m~=0);
p(:,m~=0) = sin(2*pi*f*u)./(pi*u);
p(:,m==0) = 2*f;
b = (p(2,:)-p(1,:)).*(.54+.46*cos(pi*m/c.N));
% 按两载频平均增益归一，保持滞回门限的幅度参考一致。
b = b/mean(abs(exp(-2i*pi*c.f(:)*m/c.Fs)*b.'));
end
