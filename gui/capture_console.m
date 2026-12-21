function r = capture_console()
% CAPTURE_CONSOLE 隐藏运行 GUI，记录 20 dB、四路收发前 310 帧，禁用声卡。
% R2024a 的 exportapp 可直接导出不可见窗口，构建时不改变用户音量。
root = fileparts(fileparts(mfilename('fullpath')));
addpath(root);
out = fullfile(root,'results','figures');
if ~isfolder(out), mkdir(out); end
r = [];
f = radio_console(@runSilent,'off');
cleanup = onCleanup(@() deleteIfPresent(f));
f.Position = [1 1 1380 835];
routes = findobj(f,'Tag','routes');
routes.Value = '4 路';
routes.ValueChangedFcn(routes,[]);
playLive = findobj(f,'Tag','live'); playLive.Value = false;
button = findobj(f,'Tag','run');
button.ButtonPushedFcn(button,[]);
drawnow;
exportapp(f,fullfile(out,'console.png'));
close(f);

    function data = runSilent(o)
        o.play = false; o.frames = 310;
        assert(o.db==20 && strcmp(o.mode,'cpfsk') && o.group==4 && o.H==.1);
        data = run_radio(o);
        r = data;
    end
end

function deleteIfPresent(f)
if isgraphics(f), delete(f); end
end
