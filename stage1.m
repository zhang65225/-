function r = stage1(db)
% 仿真入口，不作图，不播放。db 为 Eb/N0，单位 dB。
validateattributes(db,{'numeric'},{'real','scalar','nonnan'});
root = fileparts(mfilename('fullpath'));
addpath(genpath(fullfile(root,'src')));
c = config();
s = load(fullfile(root,'data','AudioDataFile.mat'),'Aud_data');
a = s.Aud_data;
assert(size(a,2)==16 && all(a(:)==0 | a(:)==1),'Invalid PCM');
a = logical(a);
out = false(size(a));
old = rng;
cleanup = onCleanup(@() rng(old));
rng(c.seed,'twister');
for k = 1:c.block:size(a,1)
    rows = k:min(k+c.block-1,size(a,1));
    % 转置后按列读取，保持每行 PCM 从符号位到最低位的顺序。
    b = reshape(a(rows,:).',1,[]);
    x = fsk_tx(b,c);
    y = awgn_real(x,db);
    [received,nz] = zero_rx(y,c);
    out(rows,:) = reshape(received,16,[]).';
    if k == 1
        r.tx = x(:,1:8);
        r.rx = y(:,1:8);
        r.count = nz(1:8);
        r.bits = b(1:8);
        r.detected = received(1:8);
    end
end
r.source = decode_pcm(a);
r.audio = decode_pcm(out);
r.errors = nnz(a~=out);
r.total = numel(a);
r.ber = r.errors/r.total;
r.c = c;
fprintf('Eb/N0=%g dB, errors=%d/%d, BER=%.8g, samples=%d\n',db,r.errors,r.total,r.ber,numel(r.audio));
end
