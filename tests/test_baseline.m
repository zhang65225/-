function test_baseline()
% TEST_BASELINE 用完整指定音频检查无噪声逐位恢复，包含最后单独一个样值。
addpath(fileparts(fileparts(mfilename('fullpath'))));
r = baseline_link(Inf);
assert(r.total==2560016 && r.errors==0 && isequal(r.source,r.audio));
assert(numel(r.audio)==160001);
b = logical([0 0 1 1 0 1 0]);
% 覆盖连续同码和高低频切换，单独检查过零次数，防止门限掩盖计数错误。
[z,n] = zero_rx(fsk_tx(b,r.c),r.c);
assert(isequal(b,z) && isequal(n,4+4*double(b)));
assert(isequal(decode_pcm([0 zeros(1,14) 1; 1 ones(1,15)]),[1;-32767]/32768));
q = baseline_link(12);
% 此处仅验证加噪路径生效，单个噪声点不作为算法优劣的依据。
assert(q.errors>0 && q.total==r.total);
disp('BASELINE PASS');
end
