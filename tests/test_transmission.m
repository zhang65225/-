function test_transmission()
% 为实际系统检查帧时钟、各路顺序、尾帧与接收失败时的静音。
root = fileparts(fileparts(mfilename('fullpath')));
addpath(root,genpath(fullfile(root,'src')));
for n = 1:4
    o.files = repmat({''},1,n-1);
    o.db = Inf; o.frames = 5;
    for mode = ["fsk" "cpfsk"]
        for group = 1:4
            o.mode = mode; o.group = group;
            r = transmit_audio(o);
            assert(r.ber==0 && r.fer==0 && r.syncRate==1);
            assert(r.c.Rb==256000*n+3200 && isequal(r.source,r.audio));
        end
    end
end
o.frames = Inf;
r = transmit_audio(o);
assert(r.total==501 && isequal(size(r.audio),[160001 4]) && isequal(r.source,r.audio));
o.db = 0; o.frames = 10;
r = transmit_audio(o);
assert(r.ber>0 && r.fer==1 && ~any(r.audio(:)));
% 在一条会话内先清洁、后损坏、再恢复，验证静音不压缩时间轴。
step = 0; o.control = @commands; o.frames = 24;
r = transmit_audio(o);
assert(all(r.valid(1:6)) && ~any(r.valid(9:14)) && all(r.valid(18:end)));
assert(all(r.audio(8*320+1:14*320,:)==0,'all'));
assert(isequal(r.source(17*320+1:end,:),r.audio(17*320+1:end,:)));
disp('TRANSMISSION PASS');
    function v = commands()
        step = step+1;
        v.db = Inf; v.stop = false;
        if step>=8 && step<=15, v.db = 0; end
    end
end
