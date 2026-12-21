function radio_export(d,file)
% RADIO_EXPORT 将仪表最后一帧的实际数据写成 300 dpi 论文插图。
% 隐藏绘图窗口避免改变实时仪表的背景与坐标设定。
f = figure('Visible','off','Color','w','Position',[20 20 1140 810]);
finish = onCleanup(@()delete(f));
L = tiledlayout(f,5,1,'TileSpacing','tight','Padding','compact');
heading = sprintf('2FSK    CH%d    E_b/N_0 = %g dB    BER = %.4g    FER = %.4g',...
    d.channel,d.db,d.ber,d.fer);
if isfield(d,'validSamples') && d.validSamples<320
    heading = [heading '    \fontname{SimSun}尾帧补零'];
end
title(L,heading,'FontWeight','normal','FontName','Times New Roman');
m = min([numel(d.rx),numel(d.tx),round(8*d.Fs/d.Rb)]);
t = ((-m:-1)+.5)*d.Rb/d.Fs;
x = d.rx(:); n = numel(x);
% 单边谱纵轴与仪表一致。
w = .5-.5*cos(2*pi*(0:n-1)'/n);
p = abs(fft(x.*w)).^2/(d.Fs*sum(w.^2));
p = p(1:floor(n/2)+1);
p(2:end-(mod(n,2)==0)) = 2*p(2:end-(mod(n,2)==0));
v = (-size(d.audio,1)+1:0)*1e3/d.fa;
series = {d.tx(end-m+1:end),x(end-m+1:end),10*log10(max(p,eps)),d.source(:,d.channel),d.audio(:,d.channel)};
horizontal = {t,t,(0:numel(p)-1)*d.Fs/n/1e6,v,v};
labels = {'发送信号','接收信号','PSD (dB/Hz)','原始音频','恢复音频'};
for k = 1:5
    a = nexttile(L);
    plot(a,horizontal{k},series{k},'k','LineWidth',.85);
    set(a,'Box','on','FontName','Times New Roman','FontSize',10,'TickDir','in');
    ylabel(a,sprintf('(%c)  %s',96+k,labels{k}),'Rotation',0,...
        'HorizontalAlignment','right','VerticalAlignment','middle','FontName','SimSun');
    if k<3
        xlim(a,[-8 0]); xticks(a,-8:0);
        set(a,'XGrid','on','GridLineStyle',':');
        if k==1, xticklabels(a,[]); else, xlabel(a,'相对时间  t/T_b','FontName','SimSun'); end
    elseif k==3
        xlim(a,[0 d.Fs/2e6]); xlabel(a,'频率 (MHz)','FontName','SimSun');
    else
        xlim(a,[-250 0]); ylim(a,[-1 1]*1.05);
        if k==4, xticklabels(a,[]); else, xlabel(a,'相对时间 (ms)','FontName','SimSun'); end
    end
end
exportgraphics(f,file,'Resolution',300);
end
