function plan = buildfile()
% MATLAB Build Tool 项目入口。默认不使用声卡、编译器或网络。
plan = buildplan(localfunctions);
plan.DefaultTasks = "test";
plan("test").Dependencies = ["prepare","core"];
plan("experiments").Dependencies = "prepare";
plan("figures").Dependencies = "prepare";
plan("reproduce").Dependencies = ["test","experiments","figures"];
end

function prepareTask(~)
% 核对课程文件，缺失时仅尝试从相邻的课程目录复制。
file = fullfile('data','AudioDataFile.mat');
if ~isfile(file)
    src = fullfile('..','课程设计相关资料（发给学生）','1 数字调制系统程序模板和数据文件','AudioDataFile.mat');
    assert(isfile(src),'请先把指定 AudioDataFile.mat 放到工程的 data 目录。');
    if ~isfolder('data'), mkdir('data'); end
    copyfile(src,file);
end
v = whos('-file',file,'Aud_data');
assert(isscalar(v) && isequal(v.size,[160001 16]),'Expected 160001 x 16 Aud_data');
end

function coreTask(~)
% 无需课程文件即可测试调制、同步和带宽。
addpath tests
test_frames; test_link; test_experiments;
end

function nativeTask(~)
% 可选，本地编译滞回计数并逐位核对。
build_accelerator();
end

function testTask(~)
% 无声卡集成测试，不改变系统音量。
addpath tests
test_baseline; test_transmission; test_stream(false);
test_console(); test_console(true);
end

function experimentsTask(~)
% 完整重算指标，运行时间取决于处理器，不自动覆盖参考值。
addpath experiments tests
run_comparison(); run_spacing(); run_tdm();
% 在生成图形以前补全谱测量表，避免全新目录依赖旧的绘图输出。
c = radio_config();
modes = ["fsk"; "cpfsk"];
width = [measure_spectrum(c,modes(1));measure_spectrum(c,modes(2))];
writetable(table(modes,width,c.Rb./width,'VariableNames',{'Mode','BW99_Hz','BitsPerSecHz'}),...
    fullfile('results','metrics','bandwidth.csv'));
test_reference();
end

function figuresTask(~)
% 从实测 CSV 或版本自带的整套参考表生成图形，避免交叉混用。
addpath experiments gui tests
dest = fullfile('results','metrics');
if ~isfolder(dest), mkdir(dest); end
files = dir('reference/*.csv');
present = arrayfun(@(entry)isfile(fullfile(dest,entry.name)),files);
if ~any(present)
    copyfile('reference/*.csv',dest);
elseif ~all(present)
    error('Missing measurements. Run buildtool experiments first.');
end
test_reference();
plot_comparison(); plot_tdm(); export_waveforms(); capture_console();
test_experiments(true);
end

function reproduceTask(~)
% 核对全部结果。
addpath tests
test_reference(); test_experiments(true);
end

function packageTask(~)
% 只打包 Git 已提交版本，避免将原始音频和本地编译产物带入仓库。
if ~isfolder('results'), mkdir('results'); end
[rc,msg] = system('git archive --prefix=FSK/ --format=zip --output=results/FSK-source.zip HEAD');
assert(rc==0,'%s',msg);
end
