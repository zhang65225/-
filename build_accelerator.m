function build_accelerator()
% BUILD_ACCELERATOR 可选加速。优先使用 MATLAB 已配置的 C 编译器。
root = fileparts(mfilename('fullpath'));
file = fullfile(root,'native','crossings.c');
dest = fullfile(root,'src','streaming');
addpath(dest);
clear crossings
if ~isempty(mex.getCompilerConfigurations('C','Selected'))
    mex('-R2017b','-outdir',dest,file);
elseif ispc && system('where.exe gcc > NUL')==0
    % Windows 后备方式使用本机 64 位 MinGW 和 MATLAB 导入库。
    include = fullfile(matlabroot,'extern','include');
    lib = fullfile(matlabroot,'extern','lib','win64','mingw64');
    target = fullfile(dest,['crossings.' mexext]);
    cmd = sprintf('gcc -shared -O3 -std=c11 -DMATLAB_MEX_FILE -I"%s" "%s" -L"%s" -lmex -lmx -o "%s"',...
        include,file,lib,target);
    [ret,msg] = system(cmd);
    assert(ret==0,'%s',msg);
else
    error('radio:compiler','请配置 mex -setup C，或直接用 MATLAB 版本。');
end
rehash;
assert(exist('crossings','file')==3);
addpath(genpath(fullfile(root,'src')));
stream = RandStream('mt19937ar','Seed',88);
y = randn(stream,32,20544);
y(1:4) = [0 -.1 .1 0];
c = radio_config();
for h = [0 .1 .3]
    c.H = h;
    [d,q] = crossings(y,h,true,7);
    [u,~,v] = hysteresis_rx(y,c,true);
    assert(isequal(d,u)&&q==v,'Accelerator does not match MATLAB');
end
disp('NATIVE PASS');
end
