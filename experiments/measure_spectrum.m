function [width,freq,P] = measure_spectrum(c,mode)
% MEASURE_SPECTRUM 用相同的等概率伪随机比特比较不同载波，隔离音源偏置。
% 输出 99% 占用带宽 (Hz)、频率 (Hz)、单边功率谱密度 (单位功率/Hz)。
% 局部随机流避免实验顺序影响信道噪声。汉宁窗长 4096，不重叠分段。
mode = validatestring(mode,{'fsk','cpfsk'});
stream = RandStream('mt19937ar','Seed',c.seed);
bits = rand(stream,1,32768)>.5;
if strcmp(mode,'fsk')
    x = fsk_tx(bits,c);
else
    x = cpfsk_tx(bits,c);
end
n = 4096;
win = .5-.5*cos(2*pi*(0:n-1)'/n);
freq = (0:n/2)'*c.Fs/n;
P = mean(abs(fft(reshape(x,n,[]).*win)).^2,2)/(c.Fs*sum(win.^2));
% 单边谱仅双倍计入非直流、非奈奎斯特频率，功率积分应接近 1/2。
P = P(1:n/2+1); P(2:end-1) = 2*P(2:end-1);
F = cumsum(P)/sum(P);
width = freq(find(F>=.995,1))-freq(find(F>=.005,1));
end
