function y = awgn_real(x,db)
% AWGN_REAL 对实载波矩阵逐采样点加噪，输入输出同形。db 为 Eb/N0 的分贝值。
% 每列对应一个比特。令 gamma=10^(db/10)，则方差为 (Fs/Rb)/(4*gamma)。
% 这里假定载波平均功率为 1/2，修改幅度时需同步调整噪声方差。
% 实通带噪声方差 N0*Fs/2。单位幅度余弦每比特能量为 1/(2*Rb)。
if db == Inf
    y = x;
else
    sigma = sqrt(size(x,1)/(4*10^(db/10)));
    y = x + sigma*randn(size(x));
end
end
