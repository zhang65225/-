function plot_stage2()
% 读取实验记录绘图，不重复生成噪声。零误码保留在 CSV 中，
% 对数轴仅画正值，不用人为设置的 BER 下限代替实际观测值。
root = fileparts(fileparts(mfilename('fullpath')));
addpath(root,genpath(fullfile(root,'src')));
folder = fullfile(root,'results','metrics');
dest = fullfile(root,'results','figures');
if ~isfolder(dest), mkdir(dest); end
T = readtable(fullfile(folder,'stage2.csv'),'TextType','string');
S = readtable(fullfile(folder,'threshold.csv'),'TextType','string');
names = {'A 传统','B 滤波＋传统','C 滞回','D 滤波＋滞回'};
c = config_stage2();
for k = 1:2
    if k==1
        data = T; values = ["fsk","cpfsk"]; file = 'ber';
    else
        data = S; values = [8 12 16]; file = 'threshold';
    end
    f = figure('Color','w','Position',[40 40 1050 380]);
    L = tiledlayout(f,1,numel(values),'Padding','compact','TileSpacing','compact');
    style = {'-o','--s','-.^',':d'};
    for i = 1:numel(values)
        a = nexttile(L); hold(a,'on');
        if k==1
            rows = data.Mode==values(i) & isfinite(data.EbN0);
            x = data.EbN0; heading = upper(values(i));
            xlabel(a,'E_b/N_0 (dB)'); xticks(a,0:4:24);
        else
            rows = data.EbN0==values(i);
            x = data.H; heading = sprintf('CPFSK    E_b/N_0 = %d dB',values(i));
            xlabel(a,'滞回门限 H/A'); xticks(a,0:.2:.8);
        end
        for g = 1:4
            j = rows & data.Group==c.groups(g);
            y = data.BER(j); y(y==0) = NaN;
            plot(a,x(j),y,style{g},'Color',[.1 .1 .1],'LineWidth',1.15,'MarkerSize',5);
        end
        set(a,'YScale','log','Box','on','YGrid','on','YMinorGrid','off',...
            'GridLineStyle',':','YLim',[1e-7 1],'FontSize',10);
        title(a,heading,'FontWeight','normal'); ylabel(a,'BER');
    end
    lg = legend(a,names,'Orientation','horizontal','Box','off');
    lg.Layout.Tile = 'south';
    exportgraphics(f,fullfile(dest,[file '.png']),'Resolution',300);
end

% 使用相同伪随机比特隔离信源偏置，按汉宁窗分段平均估计单边谱。
old = rng; rng(c.seed); bits = rand(1,32768)>.5; rng(old);
n = 4096;
win = .5-.5*cos(2*pi*(0:n-1)'/n);
freq = (0:n/2)'*c.Fs/n;
f = figure('Color','w','Position',[40 40 920 420]);
a = axes(f); hold(a,'on');
width = zeros(2,1);
for i = 1:2
    if i==1, x = fsk_tx(bits,c); else, x = cpfsk_tx(bits,c); end
    P = mean(abs(fft(reshape(x,n,[]).*win)).^2,2)/(c.Fs*sum(win.^2));
    P = P(1:n/2+1); P(2:end-1) = 2*P(2:end-1);
    F = cumsum(P)/sum(P);
    width(i) = freq(find(F>=.995,1))-freq(find(F>=.005,1));
    lines = {'k-','k--'};
    plot(a,freq/1e6,10*log10(P),lines{i},'LineWidth',1);
end
xlabel(a,'频率 (MHz)'); ylabel(a,'功率谱密度 (dB/Hz)');
legend(a,{'2FSK','CPFSK'},'Box','off'); box(a,'on'); grid(a,'on');
exportgraphics(f,fullfile(dest,'spectrum.png'),'Resolution',300);
writetable(table(["fsk";"cpfsk"],width,'VariableNames',{'Mode','BW99_Hz'}),fullfile(folder,'bandwidth.csv'));
end
