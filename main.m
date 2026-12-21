function r = main(db)
% MAIN 运行第一阶段仿真，返回 stage1 的结果结构体并保存恢复音频。
% main() 为无噪声测试，main(12) 指 Eb/N0 为 12 dB。
if nargin==0, db = Inf; end
r = stage1(db);
root = fileparts(mfilename('fullpath'));
if ~isfolder(fullfile(root,'results','audio'))
    mkdir(fullfile(root,'results','audio'));
end
audiowrite(fullfile(root,'results','audio','received.wav'),r.audio,r.c.fa);
plot_stage1(r,db);
end
