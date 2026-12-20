function [bits,count] = zero_rx(y,c)
% ZERO_RX 输入 y 每列为一码元。输出 bits 为判决比特，count 为对应过零次数。
% 将恰好为零的样点归入非负侧。相邻符号不同则记一次，上升和下降都计入。
% 理想码元同步。每列是一个完整码元，边界两侧不重复计数。
positive = y >= 0;
count = sum(positive(1:end-1,:) ~= positive(2:end,:),1);
% 次数达到门限时判为高频。噪声造成的额外翻转可能使低频误判为高频。
bits = count >= c.threshold;
end
