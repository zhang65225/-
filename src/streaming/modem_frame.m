function [rx,s,wave] = modem_frame(bits,c,s,db)
% MODEM_FRAME 单次处理一帧。空输入冲刷 FIR 末尾。rx 总是对应完整帧。
% c.mode、group、N 和频率由本次传输固定，db 可逐帧更新。
if isempty(s)
    s = struct('negative',false,'level',true,'tail',zeros(2*c.N,1),...
        'partial',false(1,0),'b',bandpass_fir(c),'preview',[]);
    % 本方案两频率分别振荡 2 和 4.5 周，边界相位只会取 0 或 π。
    % 查表可避免在每帧中反复计算几十万次三角函数。
    assert(isequal(c.f/c.Rb,[2 4.5]));
    x = fsk_tx([0 1],c);
    s.tones = [x -x];
end
flushing = isempty(bits);
rx = []; wave = [];
filtered = any(c.group==[2 4]);
if flushing
    if ~filtered || isempty(s.partial), return; end
    y = zeros(c.N,1);
else
    idx = double(bits);
    if strcmp(c.mode,'cpfsk')
        signs = mod([double(s.negative) double(s.negative)+cumsum(idx)],2);
        s.negative = logical(signs(end));
        idx = idx+2*signs(1:end-1);
    end
    x = s.tones(:,idx+1);
    y = awgn_real(x,db);
    preview = struct('tx',x(1:4096).','rx',y(1:4096).');
end
if filtered
    % 因果滤波保留跨帧状态。每次输出的首码元补齐上一帧，首帧丢弃初始延迟。
    [z,s.tail] = filter(s.b,1,y(:),s.tail);
    y = reshape(z,c.N,[]);
    if isempty(s.partial), y = y(:,2:end); end
end
if isfield(c,'fast') && c.fast && c.group>2
    [detected,s.level] = crossings(y,c.H,s.level,c.threshold);
elseif c.group<=2
    detected = zero_rx(y,c);
else
    [detected,~,s.level] = hysteresis_rx(y,c,s.level);
end
if filtered
    if ~isempty(s.partial)
        rx = [s.partial detected(1)];
        wave = s.preview;
        detected = detected(2:end);
    end
    s.partial = detected;
    if ~flushing, s.preview = preview; end
else
    rx = detected;
    wave = preview;
end
end
