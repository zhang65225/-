function r = simulate_link(db,mode,c,words)
% LINK 单路 PCM 四组配对实验。例 r=simulate_link(12,'cpfsk')。
% audio 每列对应 A 原始、B 滤波、C 滞回、D 滤波加滞回。
% 可选 words 为 M×16 符号幅值码；默认读完整课程数据。
if nargin<1, db = Inf; end
if nargin<2, mode = 'cpfsk'; end
if nargin<3, c = radio_config(); end
root = fileparts(mfilename('fullpath'));
addpath(genpath(fullfile(root,'src')));
if nargin<4
    s = load(fullfile(root,'data','AudioDataFile.mat'),'Aud_data');
    words = s.Aud_data;
end
validateattributes(db,{'numeric'},{'scalar','real','nonnan','>',-Inf});
mode = validatestring(mode,{'cpfsk','fsk'});
assert(size(words,2)==16 && ~isempty(words) && all(words(:)==0 | words(:)==1));
assert(c.H>=0 && c.H<1 && isscalar(c.H));
words = logical(words);
old = rng;
restore = onCleanup(@()rng(old));
rng(c.seed,'twister');
b = bandpass_fir(c);
zi = zeros(numel(b)-1,1);
phase = 0;
rawState = true; filteredState = true;
out = false(numel(words),4);
pending = [];
for k = 1:c.block:size(words,1)
    rows = k:min(k+c.block-1,size(words,1));
    bits = reshape(words(rows,:).',1,[]);
    if strcmp(mode,'cpfsk')
        [x,phase] = cpfsk_tx(bits,c,phase);
    else
        x = fsk_tx(bits,c);
    end
    % 仅加噪一次。两组滤波接收机共享同一条 FIR 输出。
    y = awgn_real(x,db);
    % FIR 延迟 N 点，暂存每块最后一个原始码元，下一块再对齐。
    % 首块丢弃延迟段，末块补 N 个零冲刷尾部。补零不计入 BER。
    input = y(:);
    if rows(end)==size(words,1), input = [input; zeros(c.N,1)]; end
    [z,zi] = filter(b,1,input,zi);
    z = reshape(z,c.N,[]);
    if k==1, z = z(:,2:end); end
    raw = [pending y];
    pending = y(:,end);
    raw = raw(:,1:size(z,2));
    first = (k-1)*16+1-(k>1);
    ix = first:first+size(z,2)-1;
    [out(ix,1),n1] = zero_rx(raw,c);
    [out(ix,2),n2] = zero_rx(z,c);
    [out(ix,3),n3,rawState] = hysteresis_rx(raw,c,rawState);
    [out(ix,4),n4,filteredState] = hysteresis_rx(z,c,filteredState);
    if k==1
        j = 1:8;
        r.tx = x(:,j); r.rx = raw(:,j); r.filtered = z(:,j);
        r.bits = bits(j); r.detected = out(j,:).';
        r.count = [n1(j);n2(j);n3(j);n4(j)];
    end
end
ref = reshape(words.',[],1);
r.source = decode_pcm(words);
r.audio = zeros(size(words,1),4);
for g = 1:4
    r.audio(:,g) = decode_pcm(reshape(out(:,g),16,[]).');
end
r.total = numel(ref);
r.errors = sum(out~=ref,1);
r.ber = r.errors/r.total;
% 条件错误概率用于观察偏向判 1 的现象，缺失某种输入时为 NaN。
r.p01 = mean(out(~ref,:),1);
r.p10 = mean(~out(ref,:),1);
r.c = c; r.mode = mode; r.db = db;
end
