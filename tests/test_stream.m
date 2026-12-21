function test_stream(device)
% 无论是否测试声卡，都禁止把实际课程音频发送到设备。
if nargin<1, device = false; end
o.files = {'','',''};
o.frames = 80; o.play = device; o.mute = true;
o.control = @control; o.display = @update;
last = 0; observed = [];
r = run_radio(o);
fprintf('device=%d frames=%d elapsed=%.3fs underruns=%d mean=%.3fms\n',...
    device,r.total,r.elapsed,r.underruns,mean(r.ms));
assert(r.total==80 && last==80 && isequal(unique(observed),[1 4]));
assert(all(r.valid(1:9)) && ~any(r.valid(22:28)) && all(r.valid(42:end)));
assert(r.elapsed>=1.56 && r.elapsed<3);
last = 0; o.play = false; o.control = @stopEarly;
r = run_radio(o);
assert(r.total==10);
disp('STREAM PASS');
    function v = control()
        v.stop = false; v.db = Inf; v.channel = 1; v.original = false;
        if last>=20 && last<30, v.db = 0; end
        if last>=30, v.channel = 4; v.original = true; end
    end
    function v = stopEarly()
        v = control(); v.stop = last>=10;
    end
    function update(d)
        last = d.frame;
        observed(end+1) = d.channel;
        assert(size(d.source,2)==4 && numel(d.rx)==4096);
    end
end
