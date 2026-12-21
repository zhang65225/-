function check = frame_crc16(bits)
% FRAME_CRC16 对整字节输入计算 CRC-16/CCITT-FALSE，输出 16 位逻辑行向量。
% 初值 FFFF，多项式 1021，不反射、不异或输出，字节和校验字段都高位在前。
% TDM 帧只校验序号和音频载荷，同步字在接收机单独验证。
persistent lut
if isempty(lut)
    % 一次生成所有单字节余数，后续每 8 位只需一次查表。
    lut = bitshift(uint16(0:255),8);
    for k = 1:8
        high = lut >= 32768;
        lut = bitshift(lut,1);
        lut(high) = bitxor(lut(high),uint16(4129));
    end
end
bytes = uint16([128 64 32 16 8 4 2 1]*double(reshape(bits,8,[])));
crc = uint16(65535);
for j = 1:numel(bytes)
    address = bitxor(bitshift(crc,-8),bytes(j));
    crc = bitxor(bitshift(crc,8),lut(1+double(address)));
end
check = logical(bitget(crc,16:-1:1));
end
