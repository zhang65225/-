function test_experiments(checkFiles)
% TEST_EXPERIMENTS 默认无音频依赖。运行全套实验后的 test_experiments(true)
% 还会审计 CSV 统计、图表和无噪声条件下的音频恢复。
if nargin==0, checkFiles = false; end
root = fileparts(fileparts(mfilename('fullpath')));
addpath(root,genpath(fullfile(root,'src')),fullfile(root,'experiments'));
c = radio_config();
before = rng;
[wf,f,p] = measure_spectrum(c,'fsk');
[wc,~,q] = measure_spectrum(c,'cpfsk');
assert(isequal(before,rng));
assert(f(1)==0 && f(end)==c.Fs/2 && all(p>=0) && all(q>=0));
assert(all(abs(sum([p q])*f(2)-.5)<.01));
assert(wf==3234000 && wc==1004000);
if checkFiles
    folder = fullfile(root,'results','metrics');
    T = readtable(fullfile(folder,'comparison.csv'),'TextType','string');
    S = readtable(fullfile(folder,'threshold.csv'),'TextType','string');
    G = readtable(fullfile(folder,'spacing.csv'),'TextType','string');
    B = readtable(fullfile(folder,'bandwidth.csv'),'TextType','string');
    assert(height(T)==64 && height(S)==108 && height(G)==32);
    assert(isequal(B.BW99_Hz,[wf;wc]));
    for data = {T,S,G}
        t = data{1};
        assert(all(abs(t.BER-t.Errors./t.Bits)<1e-12));
        assert(all(sum(t.Group==c.groups,1)==height(t)/4));
    end
    assert(all(G.Low_Hz+G.High_Hz==sum(c.f)));
    assert(all(G.Spacing_Hz==G.High_Hz-G.Low_Hz));
    assert(all(abs(G.BitsPerSecHz.*G.BW99_Hz-c.Rb)<1e-6));
    assert(all(T.Errors(isinf(T.EbN0))==0));
    assert(all(T.AudioMSE(isinf(T.EbN0))==0));
    i = T.AudioMSE>0;
    % 相同信源下，信噪比与均方误差应反推出同一信号功率。
    power = T.AudioMSE(i).*10.^(T.AudioSNR_dB(i)/10);
    assert(max(power)-min(power)<1e-12);
    for file = ["ber","threshold","quality","spacing","spectrum"]
        info = imfinfo(fullfile(root,'results','figures',file+".png"));
        assert(info.Width>1200 && info.Height>600);
    end
end
disp('EXPERIMENTS PASS');
end
