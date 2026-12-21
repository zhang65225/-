function test_reference()
% 逐列比对版本库中的参考记录。耗时和后端选择由计算机决定，不作逐值断言。
root = fileparts(fileparts(mfilename('fullpath')));
for item = ["comparison","threshold","spacing","bandwidth","tdm"]
    ref = readtable(fullfile(root,'reference',item+".csv"),'TextType','string');
    cur = readtable(fullfile(root,'results','metrics',item+".csv"),'TextType','string');
    assert(isequal(ref.Properties.VariableNames,cur.Properties.VariableNames) && height(cur)==height(ref));
    for key = string(ref.Properties.VariableNames)
        if any(key==["Avg_ms","P95_ms","Max_ms","Over20ms","Native"]), continue; end
        a = ref.(key); b = cur.(key);
        if isnumeric(a)
            same = (a==b) | (isnan(a)&isnan(b)) | ...
                (isfinite(a)&isfinite(b)&abs(a-b)<=1e-10*max(1,abs(a)));
        else
            same = a==b;
        end
        assert(all(same),'Mismatch in %s / %s',item,key);
    end
    fprintf('%s %d reference rows passed\n',item,height(cur));
end
end
