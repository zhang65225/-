function r = main(db)
% MAIN 运行第一阶段仿真，返回 stage1 的结果结构体并保存恢复音频。
% main() 为无噪声测试，main(12) 指 Eb/N0 为 12 dB。
if nargin==0, db = Inf; end
r = stage1(db);
root = fileparts(mfilename('fullpath'));
if ~isfolder(fullfile(root,'results','audio'))
    mkdir(fullfile(root,'results','audio'));
end
audiowrite(fullfile(root,'results','audio','received.wav'),r.audio,r.c.fa);
figure('Color','w','Name','2FSK');
% 前四幅图共用以码元为单位的时间轴。波形画在采样间隔中点，计数标在码元中心。
t = ((0:numel(r.tx)-1)+0.5)/r.c.N;
subplot(5,1,1); stairs(0:8,double(r.bits([1:8 8]))); ylabel('发送比特');
subplot(5,1,2); plot(t,r.tx(:)); ylabel('2FSK');
subplot(5,1,3); plot(t,r.rx(:)); ylabel('接收波形');
subplot(5,1,4); stem(0.5:7.5,r.count); hold on;
plot([0 8],[1 1]*r.c.threshold,'r--'); ylabel('过零次数'); xlabel('码元');
for k=1:4, subplot(5,1,k); xlim([0 8]); grid on; end
subplot(5,1,5); sec = (0:numel(r.audio)-1)/r.c.fa;
plot(sec,r.source,sec,r.audio); legend('原始','恢复'); xlabel('时间 (s)');
title(sprintf('BER = %.4g',r.ber));
end
