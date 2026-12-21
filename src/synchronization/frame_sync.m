function [frames,s] = frame_sync(bits,N,s)
% FRAME_SYNC 理想码元同步下，从连续比特流搜索帧。输入可跨帧、分块或为空。
% 新会话传入 []，随后原样传回 s。输出为零或多个结构体，按接收时间排序。
% 未锁定时只接受同步字与 CRC 同时正确的候选帧；搜索期间的空输出由播放时钟补静音。
[marker,len] = frame_layout(N);
if nargin<3 || isempty(s)
    s = struct('status','SEARCH','channels',N,'buffer',false(1,0),...
        'lockedFrames',0,'losses',0,'crcErrors',0,'rejected',0);
end
assert(s.channels==N,'Reset sync with [] before changing the number of channels.');
assert(isempty(bits) || isvector(bits));
assert(islogical(bits) || all(bits(:)==0 | bits(:)==1));
buf = [s.buffer logical(bits(:).')];
frames = struct('words',{},'seq',{},'ok',{});
while numel(buf)>=32
    if strcmp(s.status,'LOCKED')
        if numel(buf)<len, break; end
        if ~isequal(buf(1:32),marker)
            % 丢失同步头。保留末尾 31 位以捕获因删位而提前的下一帧头。
            % 若仅在头部插入了少量位，直接对准新帧头，避免多输出一个时隙。
            s.status = 'REACQUIRE';
            s.losses = s.losses+1;
            early = strfind(char(48+buf(1:63)),char(48+marker));
            if isempty(early)
                frames(end+1) = struct('words',false(320,16,N),'seq',NaN,'ok',false);
                buf = buf(len-30:end);
            else
                buf = buf(early(1):end);
            end
            continue
        end
        % 帧头正常时，即使 CRC 失败也消费一个完整时隙，防止后续音频提前。
        [w,q,ok] = frame_unpack(buf(1:len),N);
        s.crcErrors = s.crcErrors+~ok;
    else
        % 搜索 32 位同步字的精确匹配。先验证候选位置再锁定，避免载荷伪同步。
        loc = strfind(char(48+buf),char(48+marker));
        if isempty(loc)
            buf = buf(end-30:end);
            break
        end
        buf = buf(loc(1):end);
        s.status = 'VERIFY';
        if numel(buf)<len, break; end
        [w,q,ok] = frame_unpack(buf(1:len),N);
        if ~ok
            s.rejected = s.rejected+1;
            s.status = 'SEARCH';
            buf = buf(2:end);
            continue
        end
        s.status = 'LOCKED';
    end
    frames(end+1) = struct('words',w,'seq',q,'ok',ok);
    s.lockedFrames = s.lockedFrames+1;
    buf = buf(len+1:end);
end
s.buffer = buf;
end
