function r = run_radio(opts)
% RUN_RADIO 实时流式收发。默认走 20 ms 软件时钟，play=true 时用声卡时钟。
% Java Sound 的 SourceDataLine 内部是异步环形缓冲区，可跨过短时绘图卡顿。
if nargin==0, opts = struct(); end
if ~isfield(opts,'play'), opts.play = false; end
if ~isfield(opts,'mute'), opts.mute = false; end % 允许只用零值样点验证声卡
if ~isfield(opts,'control')
    db = 20;
    if isfield(opts,'db'), db = opts.db; end
    opts.control = @()struct('db',db,'channel',1,'original',false,'stop',false);
end
if ~isfield(opts,'files'), opts.files = {}; end
capacity = 20; % 20 帧预缓冲，400 ms
played = 0; underruns = 0; clock = []; line = []; stopped = false;
levels = zeros(320*13,numel(opts.files)+1,2);
if opts.play
    try
        format = javax.sound.sampled.AudioFormat(16000,16,1,true,false);
        line = javax.sound.sampled.AudioSystem.getSourceDataLine(format);
        closeLine = onCleanup(@()releaseLine(line));
        line.open(format,int32(2*320*(capacity+2)));
    catch err
        error('radio:device','无法打开 16 kHz 声卡，请取消“实时播放”使用软件时钟。%s',err.message);
    end
    capacity = min(capacity,floor(double(line.getBufferSize())/640));
    assert(capacity>=1,'Audio buffer smaller than 20 ms');
end
control = opts.control;
opts.control = @poll;
opts.consume = @consume;
r = transmit_audio(opts);
% 正常结束时播放缓冲尾段，提前停止直接释放。尾段仍响应停止事件。
if r.total>0 && ~stopped
    if isempty(clock), startClock(); end
    % 仅在播放头连续两秒未前进时判停滞，不能把之前的计算抖动算作设备故障。
    previous = elapsedFrames(); progress = tic;
    while ~stopped && previous<r.total
        pause(.01); poll();
        if stopped, break; end
        now = elapsedFrames();
        if now>previous, progress = tic; end
        previous = now;
        if toc(progress)>2
            error('radio:clock','Playback clock stalled');
        end
    end
end
r.underruns = underruns; r.playback = opts.play;
r.elapsed = 0;
if ~isempty(clock), r.elapsed = toc(clock); end
    function v = poll()
        drawnow limitrate;
        v = control();
        stopped = logical(v.stop);
    end
    function startClock()
        if opts.play, line.start(); end
        clock = tic;
    end
    function n = elapsedFrames()
        if opts.play, n = double(line.getLongFramePosition())/320;
        else, n = toc(clock)/.02; end
    end
    function consume(d)
        % 耗尽时记录一次欠载，软件时钟以静音补足落后的帧数。
        if ~isempty(clock)
            n = elapsedFrames();
            if n>=played
                underruns = underruns+1;
                if ~opts.play, played = ceil(n); end
            end
            if ~opts.play
                wait = (played-capacity+1-n)*.02;
                if wait>0, pause(wait); end
            end
        end
        if opts.play
            samples = d.audio(:,d.channel);
            if d.original, samples = d.source(:,d.channel); end
            pcm = int16(samples*(~opts.mute)*8192);
            bytes = typecast(pcm,'int8');
            assert(line.write(bytes,0,numel(bytes))==numel(bytes),'Short audio write');
        end
        played = played+1;
        if played==capacity, startClock(); end
        if isfield(opts,'display')
            rows = mod(d.frame-1,13)*320+(1:320);
            levels(rows,:,1) = d.source; levels(rows,:,2) = d.audio;
            if d.frame==1 || mod(d.frame,10)==0 || d.frame==d.total
                order = mod((max(0,d.frame-13)*320:d.frame*320-1),13*320)+1;
                d.source = levels(order,:,1); d.audio = levels(order,:,2);
                d.underruns = underruns;
                opts.display(d);
            end
        end
    end
end

function releaseLine(line)
% 即使用户关闭图窗或运行抛错，也不占用音频设备。
if line.isOpen(), line.stop(); line.flush(); line.close(); end
end
