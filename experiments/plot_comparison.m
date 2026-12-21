function plot_comparison()
% PLOT_COMPARISON 读取 run_comparison 和 run_spacing 的 CSV，输出 300 dpi 图。
% 对数坐标不绘制零误码或零误差点，完美恢复的 SNR=Inf 只保留在数据表。
root = fileparts(fileparts(mfilename('fullpath')));
addpath(root,genpath(fullfile(root,'src')));
folder = fullfile(root,'results','metrics');
dest = fullfile(root,'results','figures');
if ~isfolder(dest), mkdir(dest); end
T = readtable(fullfile(folder,'comparison.csv'),'TextType','string');
S = readtable(fullfile(folder,'threshold.csv'),'TextType','string');
G = readtable(fullfile(folder,'spacing.csv'),'TextType','string');
c = radio_config();
modes = ["fsk","cpfsk"];
f = make_plot(1000,400);
L = tiledlayout(f,1,2,'Padding','compact','TileSpacing','compact');
for mode = modes
    t = T(T.Mode==mode & isfinite(T.EbN0),:);
    a = draw_groups(L,t,'EbN0','BER','E_b/N_0 (dB)','BER',upper(mode));
    ylim(a,positive_limits(T.BER));
end
group_key(a);
exportgraphics(f,fullfile(dest,'ber.png'),'Resolution',300);

f = make_plot(1120,400);
L = tiledlayout(f,1,3,'Padding','compact','TileSpacing','compact');
for db = [8 12 16]
    t = S(S.EbN0==db,:);
    heading = sprintf('CPFSK    E_b/N_0 = %d dB',db);
    a = draw_groups(L,t,'H','BER','滞回门限 H/A','BER',heading);
    ylim(a,positive_limits(S.BER)); xticks(a,0:.2:.8);
end
group_key(a);
exportgraphics(f,fullfile(dest,'threshold.png'),'Resolution',300);

f = make_plot(1000,690);
L = tiledlayout(f,2,2,'Padding','compact','TileSpacing','compact');
for field = ["AudioMSE","AudioSNR_dB"]
    for mode = modes
        t = T(T.Mode==mode & isfinite(T.EbN0),:);
        if field=="AudioMSE", label='音频 MSE'; else, label='音频 SNR (dB)'; end
        a = draw_groups(L,t,'EbN0',field,'E_b/N_0 (dB)',label,upper(mode));
        if field=="AudioMSE"
            ylim(a,positive_limits(T.AudioMSE));
        else
            y = T.AudioSNR_dB(isfinite(T.AudioSNR_dB));
            ylim(a,[floor(min(y)/10)*10-1 ceil(max(y)/10)*10+1]);
        end
    end
end
group_key(a);
exportgraphics(f,fullfile(dest,'quality.png'),'Resolution',300);

f = make_plot(1120,410);
L = tiledlayout(f,1,3,'Padding','compact','TileSpacing','compact');
a = nexttile(L); hold(a,'on');
for mode = modes
    t = G(G.Mode==mode & G.Group=="A",:);
    if mode=="fsk", style = 'k-o'; else, style = 'k--s'; end
    plot(a,t.Spacing_Hz/1e3,t.BW99_Hz/1e6,style,'LineWidth',1.05);
end
format_axes(a,'载波频差 (kHz)','99% 占用带宽 (MHz)','频谱占用');
xticks(a,unique(G.Spacing_Hz)/1e3);
legend(a,{'2FSK','CPFSK'},'Box','off','Location','best');
for mode = modes
    t = G(G.Mode==mode,:); t.kHz = t.Spacing_Hz/1e3;
    a = draw_groups(L,t,'kHz','BER','载波频差 (kHz)','BER',...
        sprintf('%s    E_b/N_0 = %g dB',upper(mode),t.EbN0(1)));
    ylim(a,positive_limits(G.BER));
end
group_key(a);
exportgraphics(f,fullfile(dest,'spacing.png'),'Resolution',300);

% 功率谱采用独立随机流，频带利用率按净信息速率除以占用带宽。
f = make_plot(920,420);
a = axes(f); hold(a,'on');
width = zeros(2,1); lines = {'k-','k--'};
for i = 1:2
    [width(i),freq,P] = measure_spectrum(c,modes(i));
    plot(a,freq/1e6,10*log10(P),lines{i},'LineWidth',1);
end
format_axes(a,'频率 (MHz)','功率谱密度 (dB/Hz)','');
legend(a,{'2FSK','CPFSK'},'Box','off');
exportgraphics(f,fullfile(dest,'spectrum.png'),'Resolution',300);
writetable(table(modes.',width,c.Rb./width,'VariableNames',{'Mode','BW99_Hz','BitsPerSecHz'}),...
    fullfile(folder,'bandwidth.csv'));
end

function f = make_plot(w,h)
f = figure('Color','w','Position',[40 40 w h]);
end

function a = draw_groups(L,t,xField,yField,xLabel,yLabel,heading)
% 各组保留不同线型与点形，便于黑白打印。
a = nexttile(L); hold(a,'on');
style = {'-o','--s','-.^',':d'};
groups = ["A","B","C","D"];
logScale = ~strcmp(yField,'AudioSNR_dB');
for g = 1:4
    j = t.Group==groups(g);
    x = t.(xField); y = t.(yField);
    if logScale, y(y==0) = NaN; end
    y(~isfinite(y)) = NaN;
    plot(a,x(j),y(j),style{g},'Color',[.1 .1 .1],'LineWidth',1.15,'MarkerSize',5);
end
if logScale, set(a,'YScale','log'); end
% 留出两侧点标记所需的边距，避免与边框重合。
pad = .045*(max(x)-min(x));
xticks(a,unique(x)); xlim(a,[min(x)-pad max(x)+pad]);
format_axes(a,xLabel,yLabel,heading);
end

function lim = positive_limits(y)
% 同一次实验的所有子图使用一致的数量级范围，保留真实的细微差异。
positive = y(isfinite(y) & y>0);
if isempty(positive), lim=[1e-7 1]; return; end
lim = 10.^[floor(log10(.9*min(positive))) ceil(log10(1.05*max(positive)))];
end

function format_axes(a,xLabel,yLabel,heading)
set(a,'Box','on','YGrid','on','YMinorGrid','off','GridLineStyle',':',...
    'FontName','Times New Roman','FontSize',11,'TickDir','in');
xlabel(a,xLabel,'FontName','SimSun');
ylabel(a,yLabel,'FontName','SimSun');
title(a,heading,'FontWeight','normal','FontName','SimSun');
end

function group_key(a)
lg = legend(a,{'A 传统','B 滤波＋传统','C 滞回','D 滤波＋滞回'},...
    'Orientation','horizontal','Box','off','FontName','SimSun');
lg.Layout.Tile = 'south';
end
