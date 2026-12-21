function plot_tdm()
% 多路负载下的有效性和可靠性。时钟开销、声卡与算法计算分别测量。
root = fileparts(fileparts(mfilename('fullpath')));
T = readtable(fullfile(root,'results','metrics','tdm.csv'));
assert(height(T)==16 && all(T.Frames==501) && all(T.Errors(isinf(T.EbN0))==0));
assert(all(abs(T.FER-T.Lost./T.Frames)<1e-12) && all(T.Locked>=0 & T.Locked<=1));
folder = fullfile(root,'results','figures');
if ~isfolder(folder), mkdir(folder); end
f = figure('Color','w','Position',[40 40 960 560]);
L = tiledlayout(f,2,2,'Padding','compact','TileSpacing','compact');
a = T(T.EbN0==20,:);
nexttile(L); plot(a.Routes,a.Rate/1e6,'ko-','LineWidth',1.1);
ylabel('总码率 (Mbit/s)'); title('(a) 传输速率','FontWeight','normal');
nexttile(L); plot(a.Routes,a.BW99_Hz/1e6,'ks-','LineWidth',1.1);
ylabel('99% 占用带宽 (MHz)'); title('(b) 等概率比特谱估计','FontWeight','normal');
nexttile(L);
for db = [12 16 20]
    b = T(T.EbN0==db,:);
    if db==12, style='ko-'; elseif db==16, style='ks--'; else, style='k^:'; end
    plot(b.Routes,b.Lost,style,'LineWidth',1); hold on
end
ylim([-20 525]); legend('12 dB','16 dB','20 dB','Location','east','Box','off');
ylabel('静音帧数 / 501'); title('(c) 整帧校验结果','FontWeight','normal');
nexttile(L);
plot(a.Routes,a.Avg_ms,'ko-',a.Routes,a.P95_ms,'ks--','LineWidth',1.1);
yline(20,'k:'); legend('均值','95% 分位','20 ms 预算','Location','northwest','Box','off');
ylim([0 25]); ylabel('处理时间 (ms)'); title('(d) 20 dB 下的收发计算耗时','FontWeight','normal');
for ax = findall(f,'Type','axes').'
    xlim(ax,[.8 4.2]); xticks(ax,1:4); xlabel(ax,'通道数');
    set(ax,'YGrid','on','GridLineStyle',':','Box','on');
end
exportgraphics(f,fullfile(folder,'tdm.png'),'Resolution',300);
end
