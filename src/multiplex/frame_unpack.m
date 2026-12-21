function [words,seq,ok] = frame_unpack(bits,N)
% FRAME_UNPACK 解复用一帧。校验失败时所有路静音，seq 只在 ok 时可信。
[marker,len] = frame_layout(N);
words = false(320,16,N);
seq = NaN;
ok = false;
if ~isvector(bits) || numel(bits)~=len, return; end
if ~islogical(bits) && ~all(bits(:)==0 | bits(:)==1), return; end
bits = logical(bits(:).');
if ~isequal(bits(1:32),marker), return; end
ok = isequal(frame_crc16(bits(33:end-16)),bits(end-15:end));
if ~ok, return; end
seq = double(bits(33:48))*(2.^(15:-1:0))';
words = permute(reshape(bits(49:end-16),16,320,N),[2 1 3]);
end
