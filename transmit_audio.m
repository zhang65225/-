function r = transmit_audio(o)
% TRANSMIT_AUDIO 每个时隙送出 20 ms 音频，帧头和 CRC 也经过真实调制和噪声。
% 可选 control() 返回当前操作，consume(d) 接收本帧统计和音频，供实时运行。
if nargin<1, o = struct; end
root = fileparts(mfilename('fullpath'));
addpath(genpath(fullfile(root,'src')));
if ~isfield(o,'files'), o.files = {}; end
if ~isfield(o,'frames'), o.frames = Inf; end
if ~isfield(o,'db'), o.db = 20; end
if ~isfield(o,'group'), o.group = 4; end
if ~isfield(o,'H'), o.H = .1; end
if ~isfield(o,'mode'), o.mode = 'cpfsk'; end
if ~isfield(o,'fast'), o.fast = true; end
if ~isfield(o,'seed'), o.seed = 42; end
[words,source] = read_sources(o.files);
N = size(words,3);
[~,len] = frame_layout(N);
c = radio_config();
c.mode = validatestring(o.mode,{'cpfsk','fsk'});
validateattributes(o.group,{'numeric'},{'scalar','integer','>=',1,'<=',4});
validateattributes(o.H,{'numeric'},{'real','scalar','>=',0,'<',1});
validateattributes(o.frames,{'numeric'},{'real','scalar','positive'});
c.fast = o.fast && exist('crossings','file')==3;
c.H = o.H; c.group = o.group; c.seed = o.seed;
% 码率随通道数变化，载波和带通边缘保持相同的归一化频率。
c.Rb = len*50; c.Fs = c.N*c.Rb;
c.f = [2 4.5]*c.Rb; c.band = [1 5.5]*c.Rb;
old = rng; cleanup = onCleanup(@()rng(old)); rng(c.seed,'twister');
total = min(ceil(size(words,1)/320),floor(o.frames));
assert(total>=1,'At least one frame is required');
samples = min(size(words,1),320*total);
if samples<320*total
    words(320*total,16,N) = false;
    source(320*total,N) = 0;
end
audio = zeros(total*320,N);
errors = zeros(total,1); valid = false(total,1); locked = valid;
ms = zeros(total,1); noise = zeros(total,1);
sync = []; modem = []; ref = []; finished = 0;
delay = ismember(c.group,[2 4]); % 滤波在下一帧首部才能输出上一帧末码元
control = struct('db',o.db,'stop',false,'channel',1,'original',false);
for k = 1:total+delay
    if isfield(o,'control')
        control = o.control();
        if control.stop, break; end
    end
    start = tic;
    if k<=total
        noise(k) = control.db;
        assert(isreal(control.db) && isscalar(control.db) && control.db>-Inf,'Invalid Eb/N0');
        tx = frame_pack(words((k-1)*320+(1:320),:,:),k-1);
    else
        tx = [];
    end
    [rx,modem,wave] = modem_frame(tx,c,modem,control.db);
    if ~delay, ref = tx; end
    if isempty(rx), ref = tx; warm = toc(start); continue; end
    j = k-delay;
    % 所有错误在静音替换前统计。帧同步器只看收到的比特，参考序列只供测量。
    errors(j) = nnz(ref~=rx);
    ref = tx;
    [frames,sync] = frame_sync(rx,N,sync);
    locked(j) = strcmp(sync.status,'LOCKED');
    rows = (j-1)*320+(1:320);
    if ~isempty(frames) && frames(end).ok && frames(end).seq==mod(j-1,65536)
        valid(j) = true;
        for ch = 1:N
            audio(rows,ch) = decode_pcm(frames(end).words(:,:,ch));
        end
    end
    finished = j;
    ms(j) = 1000*toc(start);
    if j==1 && delay, ms(j) = ms(j)+warm*1000; end
    if isfield(o,'consume')
        d = wave;
        % 传输统计含填充位，界面明确区分尾帧的真实样值数。
        d.validSamples = min(320,samples-(j-1)*320);
        d.source = source(rows,:); d.audio = audio(rows,:);
        d.channel = control.channel; d.original = control.original;
        d.db = noise(j); d.Fs = c.Fs; d.fa = c.fa; d.Rb = c.Rb;
        d.ber = sum(errors(1:j))/(j*len); d.fer = 1-mean(valid(1:j));
        d.status = sync.status; d.crc = valid(j); d.frame = j;
        d.total = total; d.ms = ms(j); d.syncRate = mean(locked(1:j));
        o.consume(d);
    end
end
ix = 1:finished; rows = 1:min(samples,finished*320);
r.source = source(rows,:); r.audio = audio(rows,:);
r.c = c; r.sync = sync; r.ms = ms(ix); r.db = noise(ix);
r.valid = valid(ix); r.errors = errors(ix); r.ber = sum(r.errors)/(finished*len);
r.fer = 1-mean(r.valid); r.syncRate = mean(locked(ix)); r.total = finished;
r.bits = len*finished; r.efficiency = (len-64)/len;
end
