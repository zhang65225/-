function [x,phase] = cpfsk_tx(bits,c,phase)
% CPFSK_TX phase 为块边界相位（弧度），下次调用必须传回。
% 起始相位由此前所有码元的相位增量决定，采样时刻与 fsk_tx 一致。
if nargin<3, phase = 0; end
cycles = c.f(double(bits(:).')+1)/c.Rb;
edges = mod(phase/(2*pi)+[0 cumsum(cycles)],1);
u = ((0:c.N-1)'+.5)/c.N;
x = cos(2*pi*(u*cycles+edges(1:end-1)));
phase = 2*pi*edges(end);
end
