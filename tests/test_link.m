function test_link()
% 不依赖课程音频的测试，覆盖相位、滤波延迟、滞回保持及尾块。
root = fileparts(fileparts(mfilename('fullpath')));
addpath(root,genpath(fullfile(root,'src')));
c = radio_config();
b = [1 0 0 1 1 0];
[x,p] = cpfsk_tx(b(1),c);
assert(abs(p-pi)<1e-12);
assert(max(abs([x cpfsk_tx(b(2:end),c,p)]-cpfsk_tx(b,c)),[],'all')<1e-11);
assert(max(abs(cpfsk_tx(b,c)-fsk_tx(b,c)),[],'all')>1);
assert(all(abs(mean(cpfsk_tx(b,c).^2)-.5)<1e-12));
h = bandpass_fir(c);
assert(norm(h-fliplr(h))<1e-12 && numel(h)==2*c.N+1);
gain = abs(exp(-2i*pi*[0 c.f c.Fs/2]'*(0:2*c.N)/c.Fs)*h.');
assert(all(gain([1 4])<.02) && all(abs(gain(2:3)-1)<.02));
[~,n,q] = hysteresis_rx([.5;-.1;.1;-.3;0],c);
assert(n==1 && ~q);
[~,n,q] = hysteresis_rx([0;.1;.3],c,q);
assert(n==1 && q);
% 641 行形成两个完整块和一个仅含 1 个样值的尾块。
w = reshape(mod((1:641*16).^2,17)<8,641,16);
for mode = ["fsk","cpfsk"]
    c.block = 320;
    r = simulate_link(Inf,mode,c,w);
    assert(all(r.errors==0) && all(r.audio==r.source,'all'));
    assert(isequal(r.count(1,:),4+5*double(r.bits)));
    s = simulate_link(12,mode,c,w);
    c.block = 641;
    u = simulate_link(12,mode,c,w);
    assert(isequal(s.audio,u.audio) && isequal(s.errors,u.errors));
    % 独立用整段卷积裁剪群延迟，验证滤波路径的逐比特对齐。
    bits = reshape(w.',1,[]);
    if mode=="cpfsk", x = cpfsk_tx(bits,c); else, x = fsk_tx(bits,c); end
    old = rng; rng(c.seed,'twister'); y = awgn_real(x,12); rng(old);
    z = reshape(conv(y(:),h,'same'),c.N,[]);
    assert(isequal(s.audio(:,2),decode_pcm(reshape(zero_rx(z,c),16,[]).')));
end
c.H = 0;
r = simulate_link(12,'cpfsk',c,w);
assert(isequal(r.audio(:,1:2),r.audio(:,3:4)));
disp('LINK PASS');
end
