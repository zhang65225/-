function [bits,count] = zero_rx(y,c)
% 理想码元同步。每列是一个完整码元，边界两侧不重复计数。
positive = y >= 0;
count = sum(positive(1:end-1,:) ~= positive(2:end,:),1);
bits = count >= c.threshold;
end
