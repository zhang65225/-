function [T,S] = run_comparison()
% RUN_COMPARISON 每个工作点使用同一段完整音频和同一随机种子。
% 门限扫描另用前 1 秒、独立种子，避免把调参样本当成全段结果。
root = fileparts(fileparts(mfilename('fullpath')));
addpath(root);
folder = fullfile(root,'results','metrics');
if ~isfolder(folder), mkdir(folder); end
c = radio_config();
% 固定参考实验门限，以便 GUI 采用其他默认值时仍能复核旧数据。
c.H = .3;
T = table(); S = table();
for mode = ["fsk","cpfsk"]
    for db = [0 4 8 12 16 20 24 Inf]
        r = simulate_link(db,mode,c);
        T = [T; metrics(r)];
        fprintf('%s %g dB  %.7g %.7g %.7g %.7g\n',mode,db,r.ber);
    end
end
writetable(T,fullfile(folder,'comparison.csv'));
s = load(fullfile(root,'data','AudioDataFile.mat'),'Aud_data');
c.seed = 73;
for db = [8 12 16]
    for H = 0:.1:.8
        c.H = H;
        r = simulate_link(db,'cpfsk',c,s.Aud_data(1:c.fa,:));
        S = [S; metrics(r)];
    end
end
writetable(S,fullfile(folder,'threshold.csv'));
end

function t = metrics(r)
% 每行记录一个接收方案的原始错误数，保留零误码点的样本量。
v = ones(4,1);
% 对齐的 PCM 音频使用统一幅度标度，避免各通道独立归一化抹去失真。
% 逐样值无误时 MSE=0、音频 SNR=+Inf，和信道 Eb/N0 分开记录。
mse = mean((r.audio-r.source).^2,1).';
snrDB = 10*log10(mean(r.source.^2)./mse);
t = table(repmat(string(r.mode),4,1),v*r.db,v*r.c.H,r.c.groups.',...
    v*r.total,r.errors.',r.ber.',r.p01.',r.p10.',mse,snrDB,v*r.c.seed,...
    'VariableNames',{'Mode','EbN0','H','Group','Bits','Errors','BER','P01','P10',...
    'AudioMSE','AudioSNR_dB','Seed'});
end
