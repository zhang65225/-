function [words,audio] = read_sources(files)
% READ_SOURCES 首路直接保留课程 PCM，包括符号位。附加声道以首路时长为准。
% files 中的空路径用于可复现的合成演示，三个附加通道的频率各不相同。
if nargin==0, files = {}; end
assert(iscell(files) && numel(files)<=3,'Expected zero to three additional files.');
root = fileparts(fileparts(fileparts(mfilename('fullpath'))));
s = load(fullfile(root,'data','AudioDataFile.mat'),'Aud_data');
assert(size(s.Aud_data,2)==16 && all(ismember(s.Aud_data(:),[0 1])),'Invalid PCM data');
n = size(s.Aud_data,1);
words = false(n,16,1+numel(files));
words(:,:,1) = s.Aud_data;
audio = zeros(n,1+numel(files));
audio(:,1) = decode_pcm(words(:,:,1));
for j = 1:numel(files)
    if strlength(string(files{j}))==0
        t = (0:n-1)'/16000;
        y = .24*sin(2*pi*(220+110*j)*t).*(.6+.4*cos(2*pi*j*t));
    else
        info = audioinfo(files{j});
        last = min(info.TotalSamples,ceil(n*info.SampleRate/16000));
        [y,fs] = audioread(files{j},[1 last]);
        y = mean(y,2);
        if fs~=16000
            % 有理重采样的抗混叠滤波由 Signal Processing Toolbox 实现。
            y = resample(y,16000,fs);
        end
    end
    y = y(1:min(n,numel(y)));
    y(end+1:n,1) = 0;
    q = min(32767,max(-32767,round(y*32768)));
    words(:,:,j+1) = [q<0, bitand(uint16(abs(q)),uint16(2.^(14:-1:0)))~=0];
    audio(:,j+1) = q/32768;
end
end
