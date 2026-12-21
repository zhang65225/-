function fig = radio_console(runner,visible)
% RADIO_CONSOLE 2FSK 多路传输仪器。默认使用 run_radio。
% 可注入仿真函数和 'off' 可见性，在无声卡的环境测试操作流程。
if nargin < 1 || isempty(runner), runner = @run_radio; end
if nargin < 2, visible = 'on'; end
root = fileparts(fileparts(mfilename('fullpath')));
bg = [13 21 31]/255; panel = [21 33 46]/255; ink = [226 237 245]/255;
field = [34 50 68]/255; muted = [166 187 206]/255; mint = [74 219 176]/255;
red = [255 125 112]/255; font = 'Microsoft YaHei';
files = {'','',''}; active = false; stopping = false;
last = []; result = []; player = [];
screen = get(groot,'ScreenSize');
w = min(1380,max(960,screen(3)-72));
h = min(835,max(655,screen(4)-88));
fig = uifigure('Name','2FSK  数字通信系统','Color',bg,'Visible','off',...
    'Position',[max(10,(screen(3)-w)/2) max(20,(screen(4)-h)/2) w h],...
    'CloseRequestFcn',@dismiss);
page = uigridlayout(fig,[2 2],'BackgroundColor',bg,'RowHeight',{50,'1x'},...
    'ColumnWidth',{300,'1x'},'Padding',[14 10 14 8],'RowSpacing',10);
top = uigridlayout(page,[1 6],'BackgroundColor',bg,...
    'ColumnWidth',{235,'1x',94,102,100,100},'RowHeight',{34},'Padding',[0 8 0 8]);
loc(top,1,[1 2]);
title = label(top,1,1,'2FSK  数字通信系统');
title.FontSize = 21; title.FontWeight = 'bold';
status = label(top,1,2,'就绪'); status.FontColor = mint;
savePlot = button(top,1,3,'导出图像','export',@writePlot);
savePlot.Enable = 'off';
listen = button(top,1,4,'试听结果','listen',@replay);
listen.Enable = 'off';
cancel = button(top,1,5,'停止','stop',@requestStop); cancel.Enable = 'off';
start = button(top,1,6,'启动传输','run',@run);
start.BackgroundColor = mint; start.FontColor = bg;
left = uigridlayout(page,[17 3],'BackgroundColor',panel,...
    'ColumnWidth',{80,'1x',66},'Padding',[14 14 14 14],...
    'RowSpacing',7,'ColumnSpacing',7,'RowHeight',...
    {30,28,28,28,28,32,30,30,30,30,34,30,30,30,'1x',25,32});
loc(left,2,1);
heading(1,'信源'); routes = dropdown(1,3,{'1 路','2 路','3 路','4 路'},'routes',@setRoutes);
sourceName = gobjects(1,4); browse = gobjects(1,3);
for ch = 1:4
    sourceName(ch) = label(left,ch+1,[1 2],'');
    sourceName(ch).FontName = 'Consolas';
    if ch == 1
        sourceName(ch).Text = 'CH1   AudioDataFile.mat';
        l = label(left,ch+1,3,'固定'); l.HorizontalAlignment = 'center';
    else
        browse(ch-1) = button(left,ch+1,3,'选择',sprintf('file%d',ch),@(~,~) importFile(ch-1));
    end
end
heading(6,'传输参数');
label(left,7,1,'调制');
mode = dropdown(7,[2 3],{'CPFSK  连续相位','2FSK  相位复位'},'mode',[]);
label(left,8,1,'接收机');
group = dropdown(8,[2 3],{'A   传统过零','B   滤波 + 传统过零','C   滞回过零','D   滤波 + 滞回'},'group',@adjust);
group.Value = group.Items{4};
label(left,9,1,'门限 H/A');
threshold = number(9,[2 3],.1,[0 .999],'threshold');
label(left,10,1,'Eb/N0 (dB)');
db = number(10,2,20,[-5 40],'db');
ideal = check(10,3,'无噪声','ideal',@adjust);
knob = uislider(left,'Limits',db.Limits,'Value',db.Value,...
    'MajorTicks',[-5 0 10 20 30 40],'MinorTicks',[],'FontColor',muted,...
    'ValueChangingFcn',@slide,'ValueChangedFcn',@slide,'Tag','slider');
loc(knob,11,[1 3]); db.ValueChangedFcn = @(s,~) set(knob,'Value',s.Value);
heading(12,'监听');
playLive = check(12,[2 3],'实时播放','live',[]); playLive.Value = true;
label(left,13,1,'通道');
monitor = dropdown(13,[2 3],{'CH1'},'channel',[]);
label(left,14,1,'信号');
side = dropdown(14,[2 3],{'恢复音频','原始音频'},'original',[]);
heading(16,'实验图表');
plotList = dropdown(17,[1 2],{'误码率曲线','滞回门限扫描','功率谱对比',...
    '音频恢复质量','载波频差','多路时分复用'},'plot',[]);
button(left,17,3,'查看','plots',@viewPlot);
right = uipanel(page,'BorderType','none','BackgroundColor',bg);
loc(right,2,2); scope = radio_scope(right);
setRoutes(); adjust();
fig.Visible = visible;

    function setRoutes(~,~)
        count = routes.ValueIndex;
        monitor.Items = cellstr(compose('CH%d',1:count));
        for i = 1:3
            enabled = i<count;
            browse(i).Enable = enabled && ~active;
            if ~enabled, name = '—';
            elseif isempty(files{i}), name = '合成音频';
            else
                [~,name,ext] = fileparts(files{i});
                name = [name ext];
                if numel(name)>18, name = [name(1:14) '...']; end
            end
            sourceName(i+1).Text = sprintf('CH%d   %s',i+1,name);
            sourceName(i+1).Tooltip = files{i};
        end
    end
    function importFile(i)
        [name,folder] = uigetfile({'*.wav;*.mp3;*.flac;*.m4a','音频文件'},'选择音频');
        if isequal(name,0), return; end
        files{i} = fullfile(folder,name);
        setRoutes();
    end
    function adjust(~,~)
        threshold.Enable = group.ValueIndex>=3 && ~active;
        db.Enable = ~ideal.Value; knob.Enable = db.Enable;
    end
    function slide(~,event)
        db.Value = round(event.Value,1);
    end
    function c = control()
        c = struct('stop',stopping || ~isgraphics(fig),'db',Inf,'channel',1,'original',false);
        % 停止后试听仍需读取当前通道和原始/恢复选择，只有关闭窗口时跳过。
        if ~isgraphics(fig), return; end
        if ~ideal.Value, c.db = db.Value; end
        c.channel = monitor.ValueIndex; c.original = side.ValueIndex==2;
    end
    function refresh(d)
        if ~isgraphics(fig), return; end
        last = d;
        scope.show(d);
        drawnow limitrate;
    end
    function busy(value)
        active = value;
        if ~isgraphics(fig), return; end
        for item = {start,routes,mode,group,playLive,plotList}
            item{1}.Enable = ~value;
        end
        cancel.Enable = value;
        listen.Enable = ~value && ~isempty(result);
        savePlot.Enable = ~value && ~isempty(last);
        setRoutes(); adjust();
    end
    function run(~,~)
        if active, return; end
        extra = files(1:routes.ValueIndex-1);
        % 额外通道留空时由链路创建演示音，避免误用同一段音频。
        stopPlayer();
        opts.files = extra;
        modes = {'cpfsk','fsk'};
        opts.mode = modes{mode.ValueIndex};
        opts.group = group.ValueIndex; opts.H = threshold.Value;
        stopping = false;
        ctl = control(); opts.db = ctl.db; opts.play = playLive.Value;
        opts.control = @control; opts.display = @refresh;
        result = []; last = []; scope.clear();
        busy(true);
        status.Text = '传输中'; status.FontColor = mint;
        drawnow;
        try
            if isgraphics(fig) && ~stopping, result = runner(opts); end
            if isgraphics(fig)
                if stopping, status.Text = '已停止'; else, status.Text = '已完成'; end
            end
        catch err
            busy(false);
            if ~isgraphics(fig), return; end
            status.Text = '传输中断'; status.FontColor = red;
            if strcmp(visible,'off'), rethrow(err); end
            uialert(fig,err.message,'无法完成传输','Interpreter','none');
            return;
        end
        busy(false);
    end
    function requestStop(~,~)
        stopping = true; cancel.Enable = 'off'; status.Text = '正在停止';
    end
    function stopPlayer()
        if ~isempty(player), stop(player); player = []; end
        if isgraphics(listen), listen.Text = '试听结果'; end
    end
    function replay(~,~)
        if ~isempty(player) && isplaying(player), stopPlayer(); return; end
        c = control();
        if c.channel>size(result.audio,2)
            uialert(fig,'此通道不在上次传输结果中。','请重新运行'); return;
        end
        y = result.audio(:,c.channel);
        if c.original, y = result.source(:,c.channel); end
        if isempty(y), return; end
        player = audioplayer(.25*y,16000);
        player.StopFcn = @done;
        listen.Text = '停止试听'; play(player);
    end
    function done(~,~)
        if isgraphics(listen), listen.Text = '试听结果'; end
    end
    function writePlot(~,~)
        [name,folder] = uiputfile('*.png','导出当前采样窗口','radio.png');
        if isequal(name,0), return; end
        radio_export(last,fullfile(folder,name));
    end
    function viewPlot(~,~)
        names = {'ber','threshold','spectrum','quality','spacing','tdm'};
        path = fullfile(root,'results','figures',[names{plotList.ValueIndex} '.png']);
        if ~isfile(path)
            uialert(fig,'请先运行批量实验并生成对应图表。','找不到实验图表'); return;
        end
        f = figure('Name',plotList.Value,'Color','w','NumberTitle','off');
        a = axes(f,'Position',[0 0 1 1]); image(a,imread(path)); axis(a,'image','off');
    end
    function dismiss(~,~)
        stopping = true; stopPlayer(); delete(fig);
    end
    function t = label(parent,row,col,txt)
        t = uilabel(parent,'Text',txt,'FontName',font,'FontSize',13,'FontColor',muted);
        loc(t,row,col);
    end
    function heading(row,txt)
        t = label(left,row,1,txt); t.FontColor=ink; t.FontWeight='bold'; t.FontSize=15;
    end
    function t = button(parent,row,col,txt,tag,cb)
        t = uibutton(parent,'Text',txt,'Tag',tag,'FontName',font,'FontSize',13,...
            'BackgroundColor',field,'FontColor',ink,'ButtonPushedFcn',cb);
        loc(t,row,col);
    end
    function t = dropdown(row,col,items,tag,cb)
        t = uidropdown(left,'Items',items,'Tag',tag,'FontName',font,'FontSize',13,...
            'BackgroundColor',field,'FontColor',ink,'ValueChangedFcn',cb);
        loc(t,row,col);
    end
    function t = check(row,col,txt,tag,cb)
        t = uicheckbox(left,'Text',txt,'Tag',tag,'FontName',font,'FontColor',ink,...
            'ValueChangedFcn',cb);
        loc(t,row,col);
    end
    function t = number(row,col,value,limits,tag)
        t = uieditfield(left,'numeric','Value',value,'Limits',limits,'Tag',tag,...
            'BackgroundColor',field,'FontColor',ink,'FontSize',14,'HorizontalAlignment','left');
        loc(t,row,col);
    end
end

function loc(t,row,col)
t.Layout.Row=row; t.Layout.Column=col;
end
