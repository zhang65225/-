function r = compare_receivers(db,mode)
% COMPARE_RECEIVERS 运行四组全长对比并输出各组音频，默认 CPFSK，12 dB。
% 可通过 sound(.25*r.audio(:,2),r.c.fa) 低音量试听 B 组。
if nargin<1, db = 12; end
if nargin<2, mode = 'cpfsk'; end
r = simulate_link(db,mode);
folder = fullfile(fileparts(mfilename('fullpath')),'results','audio');
if ~isfolder(folder), mkdir(folder); end
disp(table(r.c.groups.',r.errors.',r.ber.',r.p01.',r.p10.',...
    'VariableNames',{'Group','Errors','BER','P01','P10'}));
for k = 1:4
    name = sprintf('%s_%g_dB_%s.wav',r.mode,db,r.c.groups(k));
    audiowrite(fullfile(folder,name),r.audio(:,k),r.c.fa);
end
% 逐列对齐前 8 个码元，圈出误判。四行计数采用相同坐标范围。
figure('Color','w','Name','收发对照');
L = tiledlayout(6,1,'TileSpacing','tight','Padding','compact');
title(L,sprintf('%s     E_b/N_0 = %g dB     （叉号表示误判）',upper(r.mode),db),'FontWeight','normal');
labels = {'接收波形','滤波输出','A  过零','B  滤波＋过零','C  滞回','D  滤波＋滞回'};
t = ((0:numel(r.rx)-1)+.5)/r.c.N;
m = (1:8)-.5;
peak = max([r.count(:); r.c.threshold]);
for k = 1:6
    a = nexttile(L); hold(a,'on');
    if k<=2
        y = r.rx;
        if k==2, y = r.filtered; end
        yline(a,0,'Color',[.7 .7 .7]);
        plot(a,t,y(:),'k','LineWidth',.85);
        ylim(a,1.2*max(abs(y(:)))*[-1 1]);
    else
        j = k-2;
        count = r.count(j,:);
        stem(a,m,count,'ko','MarkerSize',4,'ShowBaseLine','off');
        yline(a,r.c.threshold,'k--');
        bad = r.bits~=r.detected(j,:);
        plot(a,m(bad),count(bad),'x','Color',[.6 .1 .1],'MarkerSize',9);
        ylim(a,[0 1.75*peak]); yticks(a,[0 r.c.threshold]);
        for i = 1:8
            text(a,m(i),1.4*peak,sprintf('%d (%d→%d)',count(i),r.bits(i),r.detected(j,i)),...
                'HorizontalAlignment','center','FontSize',9);
        end
    end
    set(a,'Box','on','XLim',[0 8],'XTick',0:8,'XGrid','on','GridLineStyle',':');
    if k<6, xticklabels(a,[]); end
    ylabel(a,labels{k},'Rotation',0,'HorizontalAlignment','right','VerticalAlignment','middle');
end
xlabel(a,'归一化时间  t/T_b     数字为过零次数（发送位→判决位）');
end
