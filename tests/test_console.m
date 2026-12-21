function test_console(useRadio)
% TEST_CONSOLE 默认注入已知波形，检查交互、刷新和停止，始终关闭音响。
% test_console(true) 改为四路无噪声端到端，使用前 55 帧，需要课设信源。
if nargin==0, useRadio=false; end
root = fileparts(fileparts(mfilename('fullpath')));
addpath(root,fullfile(root,'gui'));
f = radio_console(@runner,'off');
done = onCleanup(@() closeIfOpen(f));
widget = @(tag)findobj(f,'Tag',tag);
choose(widget('routes'),'4 路');
choose(widget('channel'),'CH4');
choose(widget('live'),false);
choose(widget('ideal'),true);
assert(strcmp(widget('slider').Enable,'off'));
button = widget('run'); button.ButtonPushedFcn(button,[]);
assert(strcmp(button.Enable,'on') && strcmp(widget('export').Enable,'on'));
assert(strcmp(widget('listen').Enable,'on'));
assert(numel(findall(f,'Type','axes'))>=5);
close(f);
disp('CONSOLE PASS');

    function result = runner(o)
        c = o.control();
        assert(~o.play && numel(o.files)==3 && all(cellfun(@isempty,o.files)));
        assert(c.db==Inf && ~c.stop && c.channel==4 && ~c.original);
        if useRadio
            o.frames = 55; result = run_radio(o);
            assert(size(result.source,2)==4 && isequal(result.source,result.audio));
            return;
        end
        choose(widget('ideal'),false);
        choose(widget('db'),12);
        choose(widget('original'),'原始音频');
        c = o.control();
        assert(c.db==12 && c.original && ~c.stop);
        t = (1:4000)'/16000;
        v = .3*sin(2*pi*t*[220 330 440 550]);
        x = cos(2*pi*(1:4096)'/16);
        d = struct('tx',x,'rx',x,'source',v,'audio',v,'channel',4,...
            'db',12,'Fs',32870400,'fa',16000,'Rb',1027200,'ber',0,'fer',0,...
            'status','LOCKED','crc',true,'frame',42,'total',501,'ms',3,...
            'underruns',0,'syncRate',1);
        o.display(d);
        d.crc = false; d.fer = 1/43; d.frame = 43;
        o.display(d);
        stopControl = widget('stop');
        stopControl.ButtonPushedFcn(stopControl,[]);
        c = o.control();
        assert(c.stop && c.channel==4 && c.original);
        result = struct('source',v,'audio',v);
    end
end

function closeIfOpen(f)
if isgraphics(f), close(f); end
end

function choose(ui,value)
ui.Value = value;
if ~isempty(ui.ValueChangedFcn)
    ui.ValueChangedFcn(ui,[]);
end
end
