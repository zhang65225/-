function T = run_tdm()
% RUN_TDM 各路数均发送全部 501 帧。音源为课程 PCM 加最多三个不同频率的合成音。
% 测速为 MATLAB 收发计算耗时，不包含音频等待和显示；另行验证声卡和界面。
root = fileparts(fileparts(mfilename('fullpath')));
addpath(root);
T = table();
o.mode = 'cpfsk'; o.group = 4; o.H = .1;
for routes = 1:4
    o.files = repmat({''},1,routes-1);
    for db = [12 16 20 Inf]
        o.db = db;
        r = transmit_audio(o);
        if db==12, width = measure_spectrum(r.c,o.mode); end
        net = routes*256000;
        ms = sort(r.ms);
        mse = mean((r.source(:,1)-r.audio(:,1)).^2);
        snr = 10*log10(mean(r.source(:,1).^2)/mse);
        T = [T;table(routes,db,r.c.Rb,net,width,net/width,r.efficiency,...
            r.total,r.bits,sum(r.errors),r.ber,nnz(~r.valid),r.fer,r.syncRate,...
            mse,snr,mean(ms),ms(ceil(.95*numel(ms))),max(ms),nnz(ms>20),r.c.fast,...
            'VariableNames',{'Routes','EbN0','Rate','PayloadRate','BW99_Hz','BitsPerSecHz',...
            'Efficiency','Frames','Bits','Errors','BER','Lost','FER','Locked','MSE','SNR_dB',...
            'Avg_ms','P95_ms','Max_ms','Over20ms','Native'})];
        fprintf('%d ch %g dB BER %.5g lost %d mean %.2f ms\n',routes,db,r.ber,nnz(~r.valid),mean(ms));
    end
end
folder = fullfile(root,'results','metrics');
if ~isfolder(folder), mkdir(folder); end
writetable(T,fullfile(folder,'tdm.csv'));
end
