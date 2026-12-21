function r = baseline_link(db)
% BASELINE 单路 PCM → 2FSK → 实高斯白噪声 → 过零判决 → PCM 译码。
% r.source 和 r.audio 为全长归一化音频，r.ber 按原始 PCM 比特统计。
% r.tx、r.rx、r.bits、r.detected 和 r.count 仅保存开头 8 个码元。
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
% 固定种子使加噪结果可复现，函数退出时恢复调用者原有的随机数状态。
old = rng;
cleanup = onCleanup(@() rng(old));
rng(c.seed,'twister');
% 每块只保留 N×(16×块长) 的波形，避免整段过采样信号占用大量内存。
for k = 1:c.block:size(a,1)
    rows = k:min(k+c.block-1,size(a,1));
    % 转置后按列读取，保持每行 PCM 从符号位到最低位的顺序。
    b = reshape(a(rows,:).',1,[]);
    x = fsk_tx(b,c);
    y = awgn_real(x,db);
    [received,nz] = zero_rx(y,c);
    % 按照发送端的逆序操作恢复为每行一个样值，尾块长度由 rows 决定。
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
% 在译码前的比特矩阵上比较，避免正零和负零还原为同一幅值而漏计错误。
r.errors = nnz(a~=out);
r.total = numel(a);
r.ber = r.errors/r.total;
r.c = c;
fprintf('Eb/N0=%g dB, errors=%d/%d, BER=%.8g, samples=%d\n',db,r.errors,r.total,r.ber,numel(r.audio));
end
