function audio = decode_pcm(words)
% 最高位是符号位，其余位是绝对值，不能直接按补码解释。
magnitude = double(words(:,2:16)) * (2.^(14:-1:0))';
audio = (1-2*double(words(:,1))).*magnitude / 32768;
end
