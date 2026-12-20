function audio = decode_pcm(words)
% DECODE_PCM 将 M×16 符号幅值码译成 M×1 音频。第 2 列权重为 2^14。
% 除以 2^15 后落在 WAV 浮点输入范围内，保留原始音量比例。
% 最高位是符号位，其余位是绝对值，不能直接按补码解释。
magnitude = double(words(:,2:16)) * (2.^(14:-1:0))';
audio = (1-2*double(words(:,1))).*magnitude / 32768;
end
