function c = config_stage2()
% 两种调制共用频率。高频码元结束时相位增加半周（模 2π），
% 可区分逐码元复位与连续相位。理想过零次数 4 和 9，中点为 6.5。
c = config();
c.f = [2 4.5]*c.Rb;
c.threshold = 7;
c.H = .3; % 相对于单位载波幅度的固定滞回门限，非全局最优值
c.band = [1 5.5]*c.Rb;
c.groups = ["A","B","C","D"];
end
