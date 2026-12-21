function test_frames()
% TEST_FRAMES 不需要老师的音频文件。覆盖 CRC、时隙顺序、跨块同步与时间连续性。
root = fileparts(fileparts(mfilename('fullpath')));
addpath(genpath(fullfile(root,'src')));
old = rng;
restore = onCleanup(@() rng(old));
rng(4321,'twister');

% 已知答案独立于组帧与解帧函数，同一种 CRC 写错两次也能察觉。
u = logical(reshape((dec2bin(double('123456789'),8)-'0').',1,[]));
check = frame_crc16(u);
assert(isequal(check,logical(bitget(uint16(hex2dec('29B1')),16:-1:1))));
assert(~any(frame_crc16([u check])));

for N = 1:4
    w = rand(320,16,N)>.5;
    a = frame_pack(w,65535);
    b = frame_pack(~w,65536);
    c = frame_pack(w,1);
    assert(isrow(a) && islogical(a) && numel(a)==64+N*5120);
    for ch = 1:N
        loc = 48+(ch-1)*5120;
        assert(isequal(a(loc+(1:16)),w(1,:,ch)));
        assert(isequal(a(loc+(5105:5120)),w(end,:,ch)));
    end
    [decoded,seq,ok] = frame_unpack(b.',N);
    assert(ok && seq==0 && isequal(decoded,~w));
    for k = [1 32 33 48 49 numel(b)-16 numel(b)]
        damaged = b;
        damaged(k) = ~damaged(k);
        [decoded,~,ok] = frame_unpack(damaged,N);
        assert(~ok && ~any(decoded(:)) && isequal(size(decoded),size(w)));
    end
    [~,~,ok] = frame_unpack(a(1:end-1),N);
    assert(~ok);

    % 帧头横跨两次输入；完整校验之前保持 VERIFY，不提前播放。
    [f,s] = frame_sync([false(1,601) a(1:18)],N,[]);
    assert(isempty(f) && strcmp(s.status,'SEARCH') && numel(s.buffer)<=31);
    [f,s] = frame_sync(a(19:38),N,s);
    assert(isempty(f) && strcmp(s.status,'VERIFY'));
    [f,s] = frame_sync(a(39:end),N,s);
    assert(strcmp(s.status,'LOCKED') && f.seq==65535 && isequal(f.words,w));

    % 载荷错误时保留同步，帧头损坏时失步并在下一帧重捕获。
    for k = [18 41 1048 numel(b)]
        bad = b;
        bad(k) = ~bad(k);
        [f,t] = frame_sync(bad,N,s);
        assert(numel(f)==1 && ~f.ok && ~any(f.words(:)));
        if k<=32
            assert(strcmp(t.status,'REACQUIRE') && t.losses==1);
        else
            assert(strcmp(t.status,'LOCKED') && t.crcErrors==1);
        end
        [f,t] = frame_sync(c,N,t);
        assert(numel(f)==1 && f.seq==1 && f.ok && strcmp(t.status,'LOCKED'));
        [f,t] = frame_sync([bad c],N,s);
        assert(numel(f)==2 && ~f(1).ok && f(2).seq==1 && isempty(t.buffer));
    end

    % 前缀含假同步字，插入或删除一位。重捕获后下一帧不能错位。
    [f,t] = frame_sync([a(1:50) b c],N,[]);
    assert(t.rejected==1 && isequal([f.seq],[0 1]));
    [f,t] = frame_sync([false b c],N,s);
    assert(isequal([f.seq],[0 1]) && isempty(t.buffer));
    [f,t] = frame_sync([b(2:end) c],N,s);
    assert(numel(f)==2 && ~f(1).ok && f(2).seq==1 && isempty(t.buffer));

    % 随机长度分块与整段接收的输出逐帧相同。
    data = [false(1,109) a b c];
    start = 1; t = []; received = [];
    while start<=numel(data)
        stop = min(numel(data),start+randi(1234)-1);
        [f,t] = frame_sync(data(start:stop),N,t);
        received = [received f.seq];
        start = stop+1;
    end
    assert(isequal(received,[65535 0 1]) && isempty(t.buffer));
end
% 仅记录处理耗时，不给主机负载设置硬性的通过门槛。
timer = tic;
for k = 1:1000
    [f,s] = frame_sync(frame_pack(w,k),4,s);
end
fprintf('TDM PASS, 4 channels, pack + sync + CRC %.3f ms/frame (1000 frames)\n',toc(timer));
end
