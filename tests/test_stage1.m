function test_stage1()
addpath(fileparts(fileparts(mfilename('fullpath'))));
r = stage1(Inf);
assert(r.total==2560016 && r.errors==0 && isequal(r.source,r.audio));
assert(numel(r.audio)==160001);
b = logical([0 0 1 1 0 1 0]);
[z,n] = zero_rx(fsk_tx(b,r.c),r.c);
assert(isequal(b,z) && isequal(n,4+4*double(b)));
assert(isequal(decode_pcm([0 zeros(1,14) 1; 1 ones(1,15)]),[1;-32767]/32768));
q = stage1(12);
assert(q.errors>0 && q.total==r.total);
disp('STAGE1 PASS');
end
