function fig = plot_baseline(r,db)
% PLOT_BASELINE 展示前几个码元的判决过程和整段音频，复用已有仿真结果。
% 同类信号统一线型。误判用叉号标出，黑白打印时仍可识别。
ink = [.08 .08 .08];
err = [.60 .12 .09];
font = 'Times New Roman';
fig = figure('Name','2FSK | 收发对比','NumberTitle','off','Color','w',...
    'Units','normalized','Position',[.08 .09 .84 .81]);
layout = tiledlayout(fig,7,1,'TileSpacing','tight','Padding','compact');
n = numel(r.bits);
bad = r.bits ~= r.detected;
channel = sprintf('E_b/N_0 = %g dB',db);
if isinf(db), channel = '无噪声'; end
heading = sprintf('2FSK  过零检测     （%s， 全段 BER = %.4g）',channel,r.ber);
if any(bad), heading = [heading '     \times  误判']; end
title(layout,heading,'FontSize',12,'FontWeight','normal','FontName','SimSun','Color',ink);

names = {'发送比特','调制波形','接收波形','过零次数','判决比特','原始音频','恢复音频'};
ax = gobjects(1,7);
for k = 1:7
    a = nexttile(layout);
    ax(k) = a;
    hold(a,'on');
    set(a,'Box','on','TickDir','in','TickLength',[.003 .003],...
        'FontName',font,'FontSize',11,'XColor',ink,'YColor',ink,...
        'LineWidth',.65,'Color','w');
    ylabel(a,sprintf('(%c)  %s',96+k,names{k}),'Rotation',0,...
        'HorizontalAlignment','right','VerticalAlignment','middle',...
        'FontName','SimSun','FontSize',11);
    if k<=5
        set(a,'XLim',[0 n],'XTick',0:n,'XTickLabel',[],...
            'XGrid','on','GridLineStyle',':','GridColor','k','GridAlpha',.35);
    end
end

% 发送与判决使用相同电平刻度。码元中心的数字便于识别连续同码。
for k = [1 5]
    b = double(r.bits);
    if k==5, b = double(r.detected); end
    stairs(ax(k),0:n,b([1:n n]),'LineWidth',1.15,'Color',ink);
    ylim(ax(k),[-.35 1.35]); yticks(ax(k),[0 1]);
    for j = 1:n
        text(ax(k),j-.5,.5,num2str(b(j)),'HorizontalAlignment','center',...
            'FontName',font,'FontSize',12,'Color',ink,'Clipping','on');
    end
end
plot(ax(5),find(bad)-.5,double(r.detected(bad)),'x','MarkerSize',7,...
    'Color',err,'LineWidth',1.4);
xlabel(ax(5),'归一化时间  t/T_b','FontName','SimSun');
xticklabels(ax(5),string(0:n));

% 保留原始采样点，不平滑噪声。接收波形按实际峰值定标。
t = ((0:numel(r.tx)-1)+.5)/r.c.N;
for k = 2:3
    y = r.tx(:);
    if k==3, y = r.rx(:); end
    peak = max(1,ceil(max(abs(y))));
    yline(ax(k),0,'-','Color',[.77 .77 .77]);
    plot(ax(k),t,y,'Color',ink,'LineWidth',.95);
    ylim(ax(k),1.18*[-peak peak]); yticks(ax(k),[-peak 0 peak]);
end

% 离散计数用空心圆和竖线表示，水平虚线给出判决门限。
mid = (1:n)-.5;
stem(ax(4),mid,r.count,'Color',ink,'LineWidth',.95,'MarkerSize',5,...
    'MarkerFaceColor','w','ShowBaseLine','off');
h = r.c.threshold;
top = max([r.count h]);
ylim(ax(4),[0 top*1.72]); yticks(ax(4),[0 h]);
yline(ax(4),h,'--','Color',ink,'LineWidth',.85);
for j = 1:n
    % 数值独占一行，避免与判决门限重叠。
    text(ax(4),mid(j),1.42*top,num2str(r.count(j)),...
        'HorizontalAlignment','center','Color',ink,'FontName',font,'FontSize',11,'Clipping','on');
end
linkaxes(ax(1:5),'x');

% 上下分开展示，联动放大且保持相同纵轴，避免重叠和独立归一化掩盖失真。
sec = (0:numel(r.audio)-1)/r.c.fa;
lim = max(.05,ceil(20*max(abs([r.source(:);r.audio(:)])))/20);
plot(ax(6),sec,r.source,'Color',ink,'LineWidth',.5);
plot(ax(7),sec,r.audio,'Color',ink,'LineWidth',.5);
set(ax(6:7),'XLim',[0 sec(end)],'YLim',1.15*[-lim lim],'YTick',[-lim 0 lim]);
xticklabels(ax(6),[]);
xlabel(ax(7),'时间  t (s)','FontName','SimSun');
linkaxes(ax(6:7),'xy');
end
