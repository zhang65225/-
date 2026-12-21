function scope = radio_scope(host)
% RADIO_SCOPE 仪表区。只更新已有图元，在传输循环内不重建坐标轴。
% 传入独占的容器。scope.show(d) 传入最新实际采样和统计结果。
bg = [13 21 31]/255; panel = [21 33 46]/255; ink = [226 237 245]/255;
muted = [166 187 206]/255; blue = [102 185 255]/255;
amber = [255 191 102]/255; mint = [74 219 176]/255; red = [255 125 112]/255;
font = 'Microsoft YaHei'; mono = 'Consolas';
grid = tile(host,{75,'1x','1x',32},{'1.45x','1x'},bg,0);
cards = tile(grid,{'1x','1x'},repmat({'1x'},1,6),panel,10);
span(cards,1,[1 2]); cards.RowSpacing = 2;
names = {'误码率 BER','误帧率 FER','同步成功率','帧校验','码率 (kbit/s)','耗时 (ms)'};
values = gobjects(1,6);
for k = 1:6
    caption(cards,1,k,names{k},muted,12);
    values(k) = caption(cards,2,k,'—',ink,20);
    values(k).FontName = mono;
end

% 发送与接收采用统一配色，码元窗口与音频窗口的时间尺度相互独立。
wave = tile(grid,{24,'1x'},{'1x',54,54},panel,12);
span(wave,2,1);
caption(wave,1,1,'载波波形',ink,15);
caption(wave,1,2,'━ 发送',blue,12); caption(wave,1,3,'━ 接收',amber,12);
[carrier,tx] = axisLine(wave,2,[1 3],blue,[-8 0],[-1.5 1.5]);
hold(carrier,'on');
rx = plot(carrier,NaN,NaN,'Color',amber,'LineWidth',.85);
xlabel(carrier,'相对时间 (码元)'); ylabel(carrier,'幅度');
power = tile(grid,{24,'1x'},{'1x'},panel,12);
span(power,2,2);
caption(power,1,1,'接收功率谱密度',ink,15);
[waxis,spec] = axisLine(power,2,1,amber,[0 1],[-120 -35]);
xlabel(waxis,'频率 (MHz)'); ylabel(waxis,'dB/Hz');

voices = tile(grid,{24,'1x','1x'},{'1x',54,54},panel,12);
span(voices,3,1);
audioTitle = caption(voices,1,1,'监听波形',ink,15);
caption(voices,1,2,'━ 原始',blue,12); caption(voices,1,3,'━ 恢复',amber,12);
[a1,original] = axisLine(voices,2,[1 3],blue,[-250 0],[-1 1]);
[a2,audio] = axisLine(voices,3,[1 3],amber,[-250 0],[-1 1]);
a1.XTickLabel = []; xlabel(a2,'相对时间 (ms)');
for a = [a1 a2], a.YTick = [-1 0 1]; end
meters = tile(grid,{24,'1x'},{'1x'},panel,12);
span(meters,3,2);
caption(meters,1,1,'接收电平    RMS',ink,15);
levels = uiaxes(meters); span(levels,2,1);
% 以满刻度幅值为 0 dBFS，未启用的通道隐藏条形。
bars = barh(levels,1:4,-60*ones(1,4),.40,'BaseValue',-60,...
    'FaceColor',mint,'EdgeColor','none');
set(levels,'XLim',[-60 0],'XTick',-60:10:0,'YLim',[.5 4.5],...
    'YTick',1:4,'YTickLabel',{'CH1','CH2','CH3','CH4'},'YDir','reverse');
style(levels); levels.YGrid = 'off'; xlabel(levels,'dBFS');
foot = tile(grid,{'1x'},{'1.2x','1x','1x','1x'},bg,0);
span(foot,4,[1 2]);
sync = caption(foot,1,1,'同步   —',muted,12);
progress = caption(foot,1,2,'帧号   —',muted,12);
quality = caption(foot,1,3,'Eb/N0   —',muted,12);
miss = caption(foot,1,4,'欠载   —',muted,12);
scope = struct('show',@show,'clear',@reset);

    function show(d)
        if ~isgraphics(host), return; end
        vals = {sprintf('%.3g',d.ber),sprintf('%.3g',d.fer),...
            sprintf('%.1f%%',d.syncRate*100),'PASS',sprintf('%.1f',d.Rb/1e3),sprintf('%.2f',d.ms)};
        if d.crc
            values(4).FontColor = mint;
        else
            values(4).FontColor = red; vals{4} = 'FAIL';
        end
        for j=1:6, values(j).Text=vals{j}; end
        % 取最近八个码元。较强噪声时使用更大纵轴，保留噪声峰值。
        m = min([numel(d.rx) numel(d.tx) round(8*d.Fs/d.Rb)]);
        t = ((-m:-1)+.5)*d.Rb/d.Fs;
        y = d.rx(end-m+1:end);
        set(tx,'XData',t,'YData',d.tx(end-m+1:end));
        set(rx,'XData',t,'YData',y);
        carrier.YLim = max(1.5,ceil(max(abs(y))*1.1))*[-1 1];
        % 单边周期图，Hann 窗能量归一化，不把直流和 Nyquist 点翻倍。
        x = d.rx(:); n = numel(x);
        w = .5-.5*cos(2*pi*(0:n-1)'/n);
        p = abs(fft(w.*x)).^2/(d.Fs*sum(w.^2));
        p = p(1:floor(n/2)+1); p(2:end-(mod(n,2)==0)) = 2*p(2:end-(mod(n,2)==0));
        waxis.XLim = [0 d.Fs/2e6];
        set(spec,'XData',(0:numel(p)-1)*d.Fs/n/1e6,'YData',10*log10(max(p,eps)));
        ch = d.channel;
        audioTitle.Text = sprintf('监听波形    CH%d',ch);
        if isfield(d,'validSamples') && d.validSamples<320
            audioTitle.Text = sprintf('CH%d   尾帧补零',ch);
        end
        t = (-size(d.audio,1)+1:0)*1e3/d.fa;
        set(original,'XData',t,'YData',d.source(:,ch));
        set(audio,'XData',t,'YData',d.audio(:,ch));
        rmsDB = 10*log10(max(mean(d.audio.^2,1),1e-6));
        bars.YData = [rmsDB -60*ones(1,4-numel(rmsDB))];
        sync.Text = sprintf('同步   %s',d.status);
        progress.Text = sprintf('帧号   %d / %d',d.frame,d.total);
        quality.Text = sprintf('Eb/N0   %g dB',d.db);
        miss.Text = sprintf('欠载   %d',d.underruns);
    end
    function reset()
        for line = [tx rx original audio spec], set(line,'XData',NaN,'YData',NaN); end
        bars.YData = -60*ones(1,4);
        for j = 1:6
            values(j).Text = '—';
            values(j).FontColor = ink;
        end
        sync.Text = '同步   —'; progress.Text = '帧号   —';
        quality.Text = 'Eb/N0   —'; miss.Text = '欠载   —';
        audioTitle.Text = '监听波形';
    end
    function [a,h] = axisLine(parent,row,col,color,xlim,ylim)
        a = uiaxes(parent); span(a,row,col);
        h = plot(a,NaN,NaN,'Color',color,'LineWidth',1);
        set(a,'XLim',xlim,'YLim',ylim);
        style(a);
    end
    function style(a)
        set(a,'Color',panel,'XColor',muted,'YColor',muted,'XGrid','on',...
            'YGrid','on','GridColor',muted,'GridAlpha',.17,'FontSize',11,'Box','off');
        a.Toolbar.Visible = 'off';
        disableDefaultInteractivity(a);
    end
    function t = caption(parent,row,col,txt,color,sz)
        t = uilabel(parent,'Text',txt,'FontName',font,'FontSize',sz,'FontColor',color);
        span(t,row,col);
    end
end

function p = tile(parent,rows,cols,color,pad)
p = uigridlayout(parent,[numel(rows) numel(cols)],'RowHeight',rows,...
    'ColumnWidth',cols,'BackgroundColor',color,'Padding',pad*[1 1 1 1],...
    'RowSpacing',8,'ColumnSpacing',10);
end

function span(ui,row,col)
ui.Layout.Row = row; ui.Layout.Column = col;
end
