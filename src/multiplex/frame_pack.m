function bits = frame_pack(words,seq)
% FRAME_PACK 将 320×16×N 的 PCM 字按路分配连续时隙。每个样值高位先发。
% 序号从 0 开始按帧递增，传输其低 16 位，20 ms 的时间基准不随路数变化。
[marker,~] = frame_layout(size(words,3));
assert(size(words,1)==320 && size(words,2)==16 && ndims(words)<=3);
assert(islogical(words) || all(words(:)==0 | words(:)==1));
validateattributes(seq,{'numeric'},{'scalar','nonnegative','integer','finite'});
number = logical(bitget(uint16(mod(double(seq),65536)),16:-1:1));
payload = reshape(permute(logical(words),[2 1 3]),1,[]);
body = [number payload];
bits = [marker body frame_crc16(body)];
end
