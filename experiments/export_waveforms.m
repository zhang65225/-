function export_waveforms()
% 复现报告中的基础波形和四组判决。只关闭本次新建的图窗。
root = fileparts(fileparts(mfilename('fullpath')));
addpath(root);
dest = fullfile(root,'results','figures');
if ~isfolder(dest), mkdir(dest); end
for db = [Inf 0]
    r = baseline_link(db);
    f = plot_baseline(r,db);
    set(f,'Units','pixels','Position',[10 10 1180 840]);
    exportgraphics(f,fullfile(dest,sprintf('paper_%g.png',db)),'Resolution',300);
    close(f);
end
compare_receivers(12,'cpfsk');
f = gcf;
set(f,'Units','pixels','Position',[50 50 1100 850]);
exportgraphics(f,fullfile(dest,'receivers.png'),'Resolution',300);
close(f);
end
