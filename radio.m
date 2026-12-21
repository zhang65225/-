function fig = radio(visible)
% RADIO 从工程目录执行 radio 启动仪表。radio('off') 供自动化冒烟测试。
if nargin<1, visible = 'on'; end
visible = validatestring(visible,{'on','off'});
root = fileparts(mfilename('fullpath'));
if ~isfile(fullfile(root,'data','AudioDataFile.mat'))
    error('radio:missingSource','请将课程数字调制模板中的 AudioDataFile.mat 放在工程 data 目录。');
end
addpath(root,fullfile(root,'gui'),genpath(fullfile(root,'src')));
% 只复用本工程手动启动的仪表。隐藏测试窗口不参与复用。
if strcmp(visible,'off')
    fig = radio_console(@run_radio,'off');
    return
end
tag = ['FSKConsole:' root];
fig = findall(groot,'Type','figure','Tag',tag);
if isempty(fig)
    fprintf('正在启动 2FSK 仪表…\n');
    fig = radio_console(@run_radio,'off');
    fig.Tag = tag;
else
    fig = fig(1);
end
if strcmp(fig.WindowState,'minimized'), fig.WindowState = 'normal'; end
if strcmp(fig.WindowState,'normal'), movegui(fig,'center'); end
fig.Visible = 'on';
drawnow;
if isgraphics(fig)
    figure(fig);
    drawnow;
    fprintf('2FSK 仪表已打开。\n');
end
end
