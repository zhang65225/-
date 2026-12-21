function [marker,len] = frame_layout(N)
% FRAME_LAYOUT 双方预先约定路数，不额外发送时隙数。每路 20 ms 的 PCM。
assert(isscalar(N) && ismember(N,1:4),'TDM requires 1 to 4 channels.');
persistent syncWord
if isempty(syncWord)
    syncWord = logical(bitget(uint32(hex2dec('1ACFFC1D')),32:-1:1));
end
marker = syncWord;
len = 32+16+320*16*double(N)+16;
end
