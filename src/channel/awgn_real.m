function y = awgn_real(x,db)
% 实通带噪声方差 N0*Fs/2。单位幅度余弦每比特能量为 1/(2*Rb)。
if db == Inf
    y = x;
else
    sigma = sqrt(size(x,1)/(4*10^(db/10)));
    y = x + sigma*randn(size(x));
end
end
