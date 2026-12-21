function G = run_spacing()
% RUN_SPACING 载波间隔对带宽和误码率的影响。只用原始音频首秒。
% 中心始终为 3.25Rb，理想过零数中点 6.5，判决门限不变。
% 固定 FIR 通带和阶数，其中增益按新载频标定。Eb/N0 和噪声样本相同。
root = fileparts(fileparts(mfilename('fullpath')));
addpath(root,genpath(fullfile(root,'src')));
folder = fullfile(root,'results','metrics');
if ~isfolder(folder), mkdir(folder); end
s = load(fullfile(root,'data','AudioDataFile.mat'),'Aud_data');
c = radio_config();
c.H = .3;
db = 12;
v = ones(4,1);
G = table();
for mode = ["fsk","cpfsk"]
    for gap = [.5 1.5 2.5 3.5]
        c.f = (3.25+[-1 1]*(gap/2))*c.Rb;
        r = simulate_link(db,mode,c,s.Aud_data(1:c.fa,:));
        width = measure_spectrum(c,mode);
        item = table(repmat(mode,4,1),v*db,v*c.H,v*c.seed,c.groups.',...
            v*c.f(1),v*c.f(2),v*diff(c.f),v*width,v*c.Rb/width,...
            v*r.total,r.errors.',r.ber.',...
            'VariableNames',{'Mode','EbN0','H','Seed','Group','Low_Hz','High_Hz',...
            'Spacing_Hz','BW99_Hz','BitsPerSecHz','Bits','Errors','BER'});
        G = [G; item];
    end
end
writetable(G,fullfile(folder,'spacing.csv'));
end
