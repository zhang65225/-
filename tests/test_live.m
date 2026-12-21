function r = test_live()
% TEST_LIVE 全长声卡联调。写入设备的数据全部为零，不调节系统音量。
% 只在具备 Java Sound 声卡时手工调用。测试中 GUI 隐藏，信号和统计按实际链路更新。
root = fileparts(fileparts(mfilename('fullpath')));
addpath(root,fullfile(root,'gui'));
r = []; last = 0;
f = radio_console(@runMuted,'off');
finish = onCleanup(@()delete(f));
routes = findobj(f,'Tag','routes');
routes.Value = '4 路'; routes.ValueChangedFcn(routes,[]);
button = findobj(f,'Tag','run');
button.ButtonPushedFcn(button,[]);
assert(last==1 && r.total==501 && r.playback);
assert(isequal(r.source,r.audio) && all(r.valid));
fprintf('LIVE 20dB %d frames, %.3f s, %d underruns, %.3f ms average, %.3f ms max\n',...
    r.total,r.elapsed,r.underruns,mean(r.ms),max(r.ms));
    function out = runMuted(o)
        assert(o.play && o.group==4 && o.H==.1 && o.db==20);
        o.mute = true;
        display = o.display;
        o.display = @show;
        out = run_radio(o);
        r = out;
        function show(d)
            last = d.validSamples;
            display(d);
        end
    end
end
