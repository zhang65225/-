function fig = radio(visible)
% RADIO 从工程目录执行 radio 启动仪表。radio('off') 供自动化冒烟测试。
if nargin<1, visible = 'on'; end
root = fileparts(mfilename('fullpath'));
if ~isfile(fullfile(root,'data','AudioDataFile.mat'))
    error('radio:missingSource','请将课程数字调制模板中的 AudioDataFile.mat 放在工程 data 目录。');
end
addpath(root,fullfile(root,'gui'),genpath(fullfile(root,'src')));
fig = radio_console(@run_radio,visible);
end
