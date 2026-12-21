function [bits,count,state] = hysteresis_rx(y,c,state)
% 双门限施密特触发器。越过 +H 置高，低于 -H 置低，带内保持。
% 用最近一次越限位置实现保持逻辑，首元素保存上一块的末状态。
if nargin<3, state = true; end
v = y(:);
idx = (1:numel(v))';
idx(abs(v)<c.H) = 0;
levels = [state; v>=0];
q = reshape(levels(1+cummax(idx)),size(y));
state = q(end);
% 与普通过零检测一致，只统计同一码元内部的相邻样点变化。
[bits,count] = zero_rx(double(q)-.5,c);
end
