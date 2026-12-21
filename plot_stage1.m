function fig = plot_stage1(r,db)
% PLOT_STAGE1 展示前几个码元的判决过程和整段音频，复用已有仿真结果。
blue = [0.09 0.34 0.69];
teal = [0.00 0.48 0.44];
red = [0.82 0.22 0.10];
ink = [0.12 0.19 0.29];
fig = figure('Name','2FSK | 收发对比','NumberTitle','off','Color','w',...
    'Units','normalized','Position',[.08 .09 .84 .81]);
layout = tiledlayout(fig,7,1,'TileSpacing','compact','Padding','compact');
n = numel(r.bits);
bad = r.bits ~= r.detected;
channel = sprintf('Eb/N0 = %g dB',db);
if isinf(db), channel = '无噪声'; end
title(layout,sprintf('2FSK   |   过零检测      %s      全段 BER  %.4g',channel,r.ber),...
    'FontSize',15,'Color',ink,'Interpreter','none');
subtitle(layout,sprintf('前 %d 个码元中有 %d 个误判（红色标记）     /     判决门限 %d 次     /     全段误码 %d 位，共 %d 位',...
    n,nnz(bad),r.c.threshold,r.errors,r.total),'FontSize',10,'Color',ink);

names = {'发送比特','调制波形','接收波形','过零次数','判决比特','原始音频','恢复音频'};
ax = gobjects(1,7);
for k = 1:7
    a = nexttile(layout);
    ax(k) = a;
    hold(a,'on');
    set(a,'Box','off','TickLength',[0 0],'FontSize',10,'XColor',ink,...
        'YColor',ink,'GridColor',ink,'GridAlpha',.14,'XGrid','on',...
        'Color',[.975 .983 .995]);
    ylabel(a,names{k},'Rotation',0,'HorizontalAlignment','right',...
        'VerticalAlignment','middle','FontWeight','bold');
    if k<=5
        set(a,'XLim',[0 n],'XTick',0:n,'XTickLabel',[]);
    end
end

% 发送与判决使用相同电平刻度。码元中心的数字便于识别连续同码。
for k = [1 5]
    b = double(r.bits); color = blue;
    if k==5, b = double(r.detected); color = teal; end
    stairs(ax(k),0:n,b([1:n n]),'LineWidth',2,'Color',color);
    ylim(ax(k),[-.35 1.35]); yticks(ax(k),[0 1]);
    for j = 1:n
        label = color;
        if k==5 && bad(j)
            label = red;
            plot(ax(k),[j-1 j],[b(j) b(j)],'Color',red,'LineWidth',2.5);
        end
        text(ax(k),j-.5,.5,num2str(b(j)),'HorizontalAlignment','center',...
            'FontWeight','bold','FontSize',11,'Color',label);
    end
end
xlabel(ax(5),'码元位置');
xticklabels(ax(5),string(0:n));

% 保留原始采样点，不平滑噪声。接收波形按实际峰值定标。
t = ((0:numel(r.tx)-1)+.5)/r.c.N;
for k = 2:3
    y = r.tx(:); color = blue;
    if k==3, y = r.rx(:); color = teal; end
    peak = max(1,ceil(max(abs(y))));
    yline(ax(k),0,'-','Color',[.68 .73 .8]);
    plot(ax(k),t,y,'Color',color,'LineWidth',1.45);
    ylim(ax(k),1.18*[-peak peak]); yticks(ax(k),[-peak 0 peak]);
end

% 每根柱对应一个判决窗口，错误颜色由实际收发比特比较决定。
mid = (1:n)-.5;
bars = bar(ax(4),mid,r.count,.42,'FaceColor','flat','EdgeColor','none');
colors = repmat(teal,n,1);
colors(bad,:) = repmat(red,nnz(bad),1);
bars.CData = colors;
h = r.c.threshold;
top = max([r.count h]);
ylim(ax(4),[0 top*1.5]); yticks(ax(4),[0 h]);
yline(ax(4),h,'--','Color',ink,'LineWidth',1.4);
for j = 1:n
    % 统一在柱顶上方排列，避免低频计数标签压住判决门限。
    text(ax(4),mid(j),1.24*top,num2str(r.count(j)),...
        'HorizontalAlignment','center','Color',ink,'FontWeight','bold');
end
linkaxes(ax(1:5),'x');

% 上下分开展示，联动放大且保持相同纵轴，避免重叠和独立归一化掩盖失真。
sec = (0:numel(r.audio)-1)/r.c.fa;
lim = max(.05,ceil(20*max(abs([r.source(:);r.audio(:)])))/20);
plot(ax(6),sec,r.source,'Color',blue,'LineWidth',.8);
plot(ax(7),sec,r.audio,'Color',teal,'LineWidth',.8);
set(ax(6:7),'XLim',[0 sec(end)],'YLim',1.15*[-lim lim],'YTick',[-lim 0 lim]);
xticklabels(ax(6),[]);
xlabel(ax(7),'时间 (s)');
linkaxes(ax(6:7),'xy');
end
