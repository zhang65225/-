"""按课程任务书重建说明书。python tools/report.py [--template 文件路径] [--word]
依赖 python-docx、Pillow；可选 --word 在 Windows 新建独立 Word 进程，更新目录并导出校样。
"""
from pathlib import Path
import argparse
import csv
import hashlib
import subprocess

from docx import Document
from docx.oxml import OxmlElement as E
from docx.oxml.ns import qn
from docx.shared import Pt, Cm
from docx.enum.text import WD_ALIGN_PARAGRAPH as Align
from PIL import Image

root = Path(__file__).resolve().parents[1]
out = root/'results'/'report'
out.mkdir(parents=True, exist_ok=True)
fig = root/'results'/'figures'
data = root/'results'/'metrics'
cli = argparse.ArgumentParser(description=__doc__)
cli.add_argument('--template', type=Path)
cli.add_argument('--word', action='store_true')
args = cli.parse_args()
src = args.template or next(root.parent.glob('课程设计*/3 */课程*2FSK*过零*.docx'))
target = out/'2FSK过零检测数字传输系统设计-课程设计说明书初稿.docx'
sig = hashlib.sha256(src.read_bytes()).hexdigest()
(out/'artifact.md').write_text(f'# {src.name}\n\nSHA-256 {sig}\n\n原稿封面、任务书、成绩组成及评审表保留。正文沿用一级标题、二级标题、正文-宋体小四。正文从 1 编页，章标题另起一页，图下表上，图表逐章编号。',encoding='utf8')
d = Document(src)
body = d._element.body
# 只替换目录与评审表之间的示例正文，保留模板原生节、页眉、页脚与评分表。
assert len(body)==98 and body[38].tag==qn('w:sdt') and len(d.sections)==3
assert '方案论证' in ''.join(body[41].itertext()) and '课程设计评审表' in ''.join(body[94].itertext())
anchor = body[92]
for e in list(body)[40:92]:
    body.remove(e)
# 清除目录的旧 QPSK 缓存。Word 通过更新域写入新章节页码。
sdt = body[38]
from docx.text.paragraph import Paragraph
# 让成绩组成随原表同行；目录标题置于模板自己的分页符后，避免刷新目录时被覆盖。
Paragraph(body[34], d).paragraph_format.keep_with_next=True
toc_title=Paragraph(body[37],d)
for ind in toc_title._p.xpath('./w:pPr/w:ind'):
    ind.getparent().remove(ind)
title_run=toc_title.add_run('目  录')
title_run.font.size=Pt(18)
title_run.font.name='黑体'
title_run._element.get_or_add_rPr().rFonts.set(qn('w:eastAsia'),'黑体')
content = sdt.find(qn('w:sdtContent'))
for e in list(content):
    content.remove(e)
toc = E('w:p')
content.append(toc)
def toc_run(tag, text=None, **attrs):
    el = E('w:'+tag)
    for attr,x in attrs.items():
        el.set(qn('w:'+attr),x)
    if text: el.text = text
    run = E('w:r')
    run.append(el)
    toc.append(run)
toc_run('fldChar',fldCharType='begin',dirty='true')
toc_run('instrText',r' TOC \h \z \t "一级标题,1,二级标题,2" ')
toc_run('fldChar',fldCharType='separate')
toc_run('t','请在文字处理软件中更新目录域')
toc_run('fldChar',fldCharType='end')
def read(name):
    with (data/name).open(encoding='utf-8-sig') as f:
        return list(csv.DictReader(f))
def font(r,sz=12,east='宋体'):
    r.font.name='Times New Roman'
    r.font.size=Pt(sz)
    r._element.get_or_add_rPr().rFonts.set(qn('w:eastAsia'),east)
def par(text='',style='正文-宋体小四',indent=True):
    p=d.add_paragraph(style=style)
    anchor.addprevious(p._p)
    pf=p.paragraph_format
    pf.first_line_indent=Pt(24 if indent else 0)
    pf.space_before=pf.space_after=Pt(0)
    pf.widow_control=True
    pf._element.append(E('w:snapToGrid'))
    pf._element[-1].set(qn('w:val'),'0')
    if text:
        font(p.add_run(text))
    return p
def heading(label,main=False):
    h=par(style='一级标题' if main else '二级标题',indent=False)
    r=h.add_run(label)
    font(r,18 if main else 15,'黑体')
    h.paragraph_format.keep_with_next=True
    h.paragraph_format.page_break_before=bool(main and not label.startswith('1  '))
def cap(text,before=False):
    p=par(indent=False)
    p.alignment=Align.CENTER
    p.paragraph_format.keep_with_next=before
    font(p.add_run(text),10.5)
def image(name,label,limit=9.8):
    path=fig/name
    with Image.open(path) as im:
        width=min(14.5,limit*im.width/im.height)
    p=par(indent=False)
    p.alignment=Align.CENTER
    p.paragraph_format.line_spacing=1
    p.paragraph_format.keep_with_next=True
    p.add_run().add_picture(str(path),width=Cm(width))
    cap(label)
def grid(rows,widths,caption=None):
    if caption: cap(caption,True)
    t=d.add_table(rows=len(rows),cols=len(widths))
    anchor.addprevious(t._tbl)
    t.autofit=False
    borders=E('w:tblBorders')
    for side in ['top','bottom','insideH','left','right','insideV']:
        el=E('w:'+side)
        for k,v in {'val':'single','sz':'4','color':'666666'}.items():
            el.set(qn('w:'+k),v)
        borders.append(el)
    t._tbl.tblPr.append(borders)
    for j,w in enumerate(widths):
        t.columns[j].width=Cm(w)
    for i,row in enumerate(rows):
        tr=t.rows[i]._tr.get_or_add_trPr()
        if i==0: tr.append(E('w:tblHeader'))
        tr.append(E('w:cantSplit'))
        for j,x in enumerate(row):
            cell=t.cell(i,j)
            cell.width=Cm(widths[j])
            p=cell.paragraphs[0]
            p.alignment=Align.CENTER
            p.paragraph_format.line_spacing=Pt(19)
            p.paragraph_format.keep_with_next=(i<len(rows)-1)
            r=p.add_run(str(x))
            r.bold=(i==0 and bool(caption))
            font(r,10.5)
def formula(text,code):
    p=par(indent=False)
    p.alignment=Align.CENTER
    math=E('m:oMath')
    r=E('m:r')
    t=E('m:t')
    t.text=text
    r.append(t)
    math.append(r)
    p._p.append(math)
    font(p.add_run('　　　（式'+code+'）'))
comparison=read('comparison.csv')
assert len(comparison)==64
def select(mode,db):
    rows=[r for r in comparison if r['Mode']==mode and float(r['EbN0'])==db]
    assert ''.join(r['Group'] for r in rows)=='ABCD'
    return rows
heading('1  方案论证',True)
heading('1.1  设计目标与验收依据')
par('在同一条含噪信道中，接收机能否凭过零次数区分两个载频，并完整恢复音乐？课程任务书要求传输至少一路指定信号，采用二进制频移键控（2FSK）和过零检测解调，同时评价传输有效性与可靠性[1]。实验首先验证单路链路，再将同一接收方法用于最多四路音频。')
par('指定音源为已完成脉冲编码调制（PCM）的单声道样值。每个样值占 16 位，采样率为 16 kHz，原始速率为 256 kbit/s[2]。取样值的符号和幅值直接参与比特比较，可避免只靠听感判断。无噪声验收要求逐位无差异、有噪声实验则记录判决错误的方向、频率及其对音频波形的影响。')
heading('1.2  系统构成与方案选择')
par('固定时隙能让接收端按位置拆分音源，连续输入也不需要逐帧传送声道名称。复用后各路共享载波产生器、信道及解调器，减少重复运算。代价是总速率随路数增加，整帧校验失败还会同时中断多路声音。')
par('2FSK 用低频表示 0、高频表示 1。接收机按码元计数，只需已知码元时间，无须恢复与发送端同相的载波。零点附近的高频噪声会引起额外翻转，因此分别考察带通滤波和双门限判决。前者削弱带外噪声，后者要求信号跨过相反门限才改变状态。两者都有可能抑制真实的边沿，必须通过对照实验选择参数。')
heading('1.3  可行性与边界条件')
par('仿真采用理想码元时钟，接收端从比特流自行寻找帧头。每个码元采样 32 点，高频载波每周期约 7.11 点，满足采样要求。按 20 ms 分块保存相位、滤波器状态和滞回状态，避免一次生成整段过采样载波。本实验只模拟加性高斯白噪声（AWGN），结果未覆盖多径、独立时钟漂移或射频硬件非线性。')
heading('2  系统设计',True)
heading('2.1  信号流程与时分复用')
grid([['PCM 音源','→','时分复用与组帧','→','2FSK 调制'],['音频播放','←','解帧、校验与静音','←','过零检测解调']], [2.9,.9,5.4,.9,4.3])
cap('图2.1  发送与接收处理顺序（右侧两端通过 AWGN 信道连接）')
par('图2.1 中的每个时隙存放一路音频的 320 个连续样值。指定音源首位为符号，其余 15 位为绝对值，译码时先求幅值，再赋符号并除以 32768。附加音源下混至单声道，重采样到 16 kHz，短音频补零。每个样值以最高位在前的顺序发送。')
grid([['字段','位数','用途'],['帧同步字','32','搜索十六进制 1ACFFC1D'],['帧序号','16','由零递增，满 65536 回绕'],['音频时隙','5120 × N','按通道顺序连续排列'],['循环冗余校验','16','覆盖序号和全部音频时隙']], [3.5,3.1,7.8],'表2.1  固定时长通信帧结构')
par('令 N 为复用路数。每秒产生 50 帧，表2.1 中的帧头与校验共占 64 位，开销恒为 3.2 kbit/s。单路加帧与单路裸 PCM 的码率不同，实验分别报告。')
formula('R = 50 × (5120 N + 64)  bit/s','2-1')
heading('2.2  载波与相位连续性')
par('单路未组帧对照实验固定低、高频为 512 kHz 和 1152 kHz，分别在每个码元中振荡 2 周和 4.5 周。两载波初始相位若逐码元清零，高频码元结束后的相位会跳变。连续相位频移键控（CPFSK）则将当前码元的终相作为下一个码元的初相。设第 k 个码元频率为 f(k)，持续时间为 T，相位递推遵循式2-2。')
formula('φ(k + 1) = [φ(k) + 2π f(k) T] mod 2π','2-2')
par('若两种载频都在一个码元内振荡整数周，直接复位也可保持相位连续。为隔离相位的作用，两组使用完全相同的非整数高频周期数。')
heading('2.3  噪声模型与滤波器')
par('载波幅度为 1，平均功率为 1/2。以 γ 表示每比特能量与噪声功率谱密度之比的线性值，实通带噪声的采样方差为每码元采样点数除以 4γ。')
formula('σ² = 32 / (4γ) = 8 / γ','2-3')
par('在 0 dB 时 γ 等于 1，标准差约为 2.83。无噪声实验直接旁路加噪函数。带通滤波器采用 65 抽头线性相位有限冲激响应结构，用汉明窗截断两个理想低通冲激响应之差。单路未组帧时设计通带边界为 256 kHz 和 1408 kHz。32 点群延迟等于一个码元，故保留一列待对齐的数据，在末尾冲刷滤波器后丢弃补零。')
heading('2.4  双门限检测与同步控制')
par('普通检测比较相邻样点的正负，计数窗口不跨越码元边界。双门限检测将样点达到正门限时的输出置高，达到负门限时置低，处于两者之间则保持前一个状态。理想低、高频分别约有 4 次和 9 次过零，计数达到 7 判为 1。比较器的振幅门限 H 与过零次数门限 7 分别作用于样点和码元。')
par('先搜索 32 位同步字，再对候选帧校验。CRC 采用 CCITT-FALSE 参数，多项式为十六进制 1021，初值为 FFFF，高位先行。锁定后如帧头正确而校验失败，整帧各通道静音 20 ms，继续按帧长接收。帧头失配时重新捕获。该策略防止错误符号位产生大幅脉冲，但会把某一路的局部错码扩展为各路共同的短时静音。')
heading('2.5  实时调度与测量口径')
par('多路复用后仍令两个载频分别为总码率的 2 倍和 4.5 倍，仿真采样率为总码率的 32 倍。四路时两个载频为 2.0544 MHz 和 4.6224 MHz，仿真采样率为 32.8704 MHz。接收端只需对选中的通道以 16 kHz 播放。')
par('每帧处理 320 个样值。调制器在帧间保留终相，接收端保留滤波器状态和滞回比较器电平。声卡通过环形缓冲区连续读取数据，启动前最多缓存 20 帧，约 400 ms。绘图每 10 帧更新一次，避免每 20 ms 重建一次坐标轴。软件时钟用于不接声卡的演示。')
par('按照课程要求[3]分别评估有效性和可靠性。原始误码率在检错静音前按全部发送位计算，误帧率统计未恢复出有效载荷的帧比例。锁定帧比例统计接收机处于锁定状态的时间占比。同步头正确而载荷校验失败时，接收机仍可维持锁定，此时能听到短暂静音。')
heading('3  系统建模与调试',True)
heading('3.1  音频编译码与基础波形')
par('在 MATLAB R2024a 中导入课程数据的 Aud_data 矩阵，共 160001 行、16 列。先按行串行化，再按逆序还原，逐位验证 2560016 位。基础实验用每码元 2 周和 4 周的载波，计数达到 6 判为 1，以便先独立验证过零原理。')
image('paper_Inf.png','图3.1  基础链路无噪声调制、判决与恢复音频',10.9)
par('图3.1 的前六个码元均为 0，过零次数为 4，随后两个为 1，过零次数为 8。恢复波形与原始波形对齐，完整数据零误码，保存为 WAV 后读回也逐样值相同。最后一个样值单独成块，验证了不足 320 行时仍能完整输出。')
heading('3.2  含噪接收与错误定位')
par('将输入改为 0 dB 并保持基础调制参数。图3.2 前八个码元的计数均超过 6，接收机全部判为 1。若一个样值的符号位与幅值位均判为 1，输出为 −32767/32768，接近 −1。整段误码率为 0.6434，表明这一检测器存在明显的判决偏置。')
image('paper_0.png','图3.2  基础链路在 0 dB 下的过零计数及误判',10.5)
par('若输出长期为 1，误码率就接近输入数据中 0 的占比。音频信源的两种比特出现概率并不相等，因此误码率可以超过 50%。后续用同一音源和同一噪声实现对照，避免随机扰动掩盖改进幅度。')
heading('3.3  滤波、滞回和跨块状态验证')
par('将载波改为第 2 章的对照参数。每次调制只加噪一次，再把接收波形分流。A 组直接计数，B 组先带通滤波，C 组先双门限滞回，D 组先滤波再滞回。图3.3 中的括号给出发送位和判决位，虚线标出次数门限。')
image('receivers.png','图3.3  CPFSK 在 12 dB、H = 0.3 下的四组逐码元判决',10.3)
par('图3.3 的第八个码元发送 1，B 组计数为 9，D 组只计得 6 次，出现漏判。先将一段数据分为多个块，再与整段卷积结果对照，可排除滤波群延迟未补偿带来的错位。令 H 为零，两条滞回支路分别与普通支路一致。')
heading('3.4  帧同步和静音测试')
par('用已知字符串 123456789 验证 CRC 余数为十六进制 29B1。对一至四路分别插入不定长前缀，再在帧头中间切块，搜索器在收齐帧头后等待完整校验，确认通过才输出。逐次翻转同步字、序号、载荷和校验字段的一位，均未将坏载荷送入音频。连续发送坏头帧与正常帧时，前一帧静音，后一帧正确恢复。')
par('另用 65535、0、1 三个连续序号跨越回绕点，多次随机切分比特流，接收顺序保持一致。四路连续组帧、搜索及解帧共 1000 次，平均每帧约 0.315 ms。该耗时仅包括帧协议，不含载波计算、绘图和声卡输出。')
heading('3.5  实时监听与界面验证')
image('console.png','图3.4  四路实时传输界面与信号监视')
par('图3.4 设置 CPFSK、带通加滞回、振幅门限 0.1，能量比为 20 dB。第一路送入课程音频，另外三路使用不同频率的合成音。按软件时钟运行至第 310 帧时，误码计数和缓冲欠载计数均为零。界面可在运行中改变噪声强度和监听通道。')
par('另用静音声卡输出独立验证硬件时钟。先在无噪声状态传输，显示第 20 帧后将能量比降至 0 dB，显示第 30 帧后恢复无噪声并从第一路切换到第四路。连续输出 80 帧，标称时长 1.60 s，实测 1.623 s，未记录欠载。该测试验证声卡交互和缓冲行为，未对听感作主观评价。')
heading('4  系统性能分析',True)
heading('4.1  功率谱与传输有效性')
par('取 32768 个等概率伪随机比特，两种调制使用相同序列。采样率为 8.192 MHz，每 4096 点加汉宁窗、计算频谱并按段平均，频率分辨率为 2 kHz。对实信号单边功率谱积分，分别找出累计功率达到 0.5% 与 99.5% 的频率，取二者之差为 99% 占用带宽。')
image('spectrum.png','图4.1  相位复位 2FSK 与连续相位 2FSK 的单边功率谱密度')
bw=read('bandwidth.csv')
grid([['调制方式','带宽 / MHz','频带利用率 / [bit/(s·Hz)]']]+[[r['Mode'].upper(),f"{float(r['BW99_Hz'])/1e6:.3f}",f"{float(r['BitsPerSecHz']):.4f}"] for r in bw],[3.6,3.6,7.2],'表4.1  未组帧单路 256 kbit/s 信号的带宽与频带利用率')
par('图4.1 中相位复位导致较强的带外分量。表4.1 中的利用率由净码率除以占用带宽得到。相位连续时占用带宽减少约 68.95%。这一结果针对所选载频与相位复位基准，使用整数周期载频时不应直接套用。')
heading('4.2  过零检测可靠性')
par('用完整音频的原始比特统计误码率，CRC 静音不参与此项单路实验。每个工作点统计 2560016 位，固定噪声种子 42，H 取 0.3。零误码表示有限试验中没有观察到错误，对数纵轴省略这些点。')
image('ber.png','图4.2  两种调制下四组过零检测方案的误码率')
grid([['能量比 / dB','A 直接','B 滤波','C 滞回','D 联合']]+[[str(db)]+[f"{float(r['BER']):.4g}" for r in select('cpfsk',db)] for db in [0,4,8,12,16,20,24]],[3.2,2.8,2.8,2.8,2.8],'表4.2  CPFSK 全段音频的实测误码率')
par('图4.2 和表4.2 表明，D 组在 0、4 dB 的采样点上误码率最低。到 12 dB，B 组仅错 4769 位，D 组错 19677 位。加入滞回后，0 判成 1 的条件概率由 0.002646 降至 0.000020，但 1 判成 0 的条件概率由 0.000449 升至 0.021526。较大的振幅门限减少虚假翻转，也可能使部分高频边沿未能进入当前计数窗口。')
heading('4.3  滞回门限与频差选择')
image('threshold.png','图4.3  不同能量比下的门限扫描')
par('图4.3 使用首秒 PCM 数据、种子 73，以 0.1 为步长扫描 0 至 0.8。在 8 和 12 dB 时，D 组在扫描点 0.1 取得最低误码率。改用种子 101 与整段音频复核，12 dB 下 B 组错 4673 位，D 组错 2236 位，减少约 52.2%。验证只更换了噪声，音源未换，因此该门限仍需在其他信号上复验。')
image('spacing.png','图4.4  中心频率固定时的载波间隔与传输性能')
par('图4.4 固定中心频率 832 kHz 和滤波通带，在 12 dB 下取首秒音频。CPFSK 的 B 组在 128、384、640、896 kHz 四个频差上，误码率分别约为 0.01267、0.02407、0.00190、0.01712。640 kHz 是这四个候选中的最低点。频差继续增大时载频接近通带边缘，应兼顾噪声与滤波波形失真。')
heading('4.4  音频失真')
image('quality.png','图4.5  音频均方误差与恢复信噪比')
par('图4.5 逐样值计算归一化原音与恢复音频之差。音频信噪比用原信号总平方和除以误差平方和后取十倍常用对数。12 dB 时 CPFSK 的 B 组和 D 组均方误差分别为 0.000828 与 0.000176，恢复信噪比分别为 5.23 dB 与 11.95 dB。尽管 D 组比特错误更多，错误位的权重和方向不同，使音频误差功率反而更低。评价音乐传输应同时报告比特和样值指标。')
heading('4.5  多路复用与实时性')
tdm=read('tdm.csv')
def channel(n,db):
    return next(r for r in tdm if int(r['Routes'])==n and float(r['EbN0'])==db)
par('采用 CPFSK 和 D 组接收机，H 取 0.1。每路末尾补齐到 501 帧，输出时裁回原长。表4.3 的带宽用与图4.1 相同的随机比特口径计算，帧效率为单帧有效时隙长度占比。处理时间为本机收发计算的实测值，不包括声卡等待和图形刷新。')
grid([['路数','总速率\n(kbit/s)','帧效率\n(%)','带宽\n(MHz)','均值\n(ms)','95 分位\n(ms)']]+[
    [r['Routes'],f"{float(r['Rate'])/1e3:.1f}",f"{100*float(r['Efficiency']):.2f}",f"{float(r['BW99_Hz'])/1e6:.3f}",f"{float(r['Avg_ms']):.2f}",f"{float(r['P95_ms']):.2f}"]
    for r in [channel(n,20) for n in range(1,5)]],[1.5,2.7,2.5,2.6,2.3,2.8],'表4.3  20 dB 下的复用效率与单帧处理时间')
image('tdm.png','图4.6  不同复用路数下的带宽、误帧及运行指标')
low,mid,high=[channel(4,x) for x in (12,16,20)]
par(f"表4.3 中四路总速率达到 1027.2 kbit/s，帧效率提升至 99.69%，代价是占用约 4.03 MHz。图4.6 中四路 20 dB 运行实测 {high['Frames']} 帧，误码 {high['Errors']} 位，帧锁定比例 {float(high['Locked']):.1%}。最大单帧耗时为 {float(high['Max_ms']):.2f} ms，有 {high['Over20ms']} 帧超过 20 ms。设备负载会影响计时，应同时检查缓冲而不能只看平均值。")
par(f"四路每帧长达 20544 位。12 dB 时虽然原始误码率仅为 {float(low['BER']):.4%}，仍有 {low['Lost']} 帧不可用，接收机整段静音。16 dB 时，{mid['Errors']} 个错误比特对应 {mid['Lost']} 个不可用帧。误帧率统计同时包含同步失败与检错失败，因此不能从位误码率直接推断可听时长。")
heading('4.6  适用场景与局限')
par('系统适用于实验室多通道教学演示和短时音频传输研究。整帧静音会使低信噪比下的语音断续，不宜直接承担应急通知。试听时宜降低初始音量并限制异常脉冲，避免突发高幅度声音影响听力。录音采集和公开演示需尊重授权及隐私，不将课堂音源随代码公开。多语种音频可按需选择监听通道。优先采用仿真验证和按需分块处理，减少不必要的设备占用与重复计算。')
heading('5  总结',True)
par('本设计完成了指定音频的调制、噪声传输、过零解调和恢复，进一步用时分复用把四路 PCM 放入同一条链路。无噪声逐位测试和帧错误注入分别验证了基本可逆性与接收机的异常处理。')
par('实验中最容易误判的现象是 0 dB 恢复音频接近负满幅。把发送位、过零次数和判决位逐项对齐后，可以从虚假过零追溯到 PCM 符号与幅值的错误。选择门限时也需要同时观察两种误判方向，单看总误码率难以说明为什么改进方法在某些工作点反而变差。')
par('后续可在保持过零检测结构的前提下，加入独立时钟偏差和窄带干扰，研究计数窗口漂移如何影响重捕获和静音时长。对于多路接收，还应比较整帧校验与分时隙校验的开销和丢失范围。')
heading('5.1  分工与个人体会')
par('小组成员与本人承担的工作　____________________________')
par('本人解决的调试问题及验证依据　________________________')
par('个人体会与改进建议　__________________________________')
heading('参考文献',True)
for ref in ['[1] 湖北工业大学电气与电子工程学院. 课程设计任务书：2FSK-过零检测数字传输系统设计[Z]. 通信原理课程设计教学资料.',
            '[2] 湖北工业大学电气与电子工程学院. 数字调制系统程序模板和数据文件[DS]. AudioDataFile.mat，read_AudioDataFile.m 及说明文件.',
            '[3] 湖北工业大学电气与电子工程学院. 2022 通信原理课设[Z]. 2022：3-5.']:
    p=par(ref,indent=False)
    p.paragraph_format.left_indent=Pt(18)
    p.paragraph_format.first_line_indent=Pt(-18)
assert hashlib.sha256(src.read_bytes()).hexdigest()==sig
d.save(target)
if args.word:
    # 新建专用 Word 实例。若检测到用户已有文档则退出，不更改其显示或进程状态。
    command = r"""
$ErrorActionPreference='Stop'
$w=New-Object -ComObject Word.Application
if ($w.Documents.Count -ne 0) {throw 'Word instance is not isolated'}
try {
    $w.Visible=$false
    $w.DisplayAlerts=0
    $w.AutomationSecurity=3
    $doc=$w.Documents.Open($env:REPORT_PATH,$false,$false,$false)
    try {
        $doc.Repaginate()
        if($doc.TablesOfContents.Count -ne 1){throw 'Expected one TOC'}
        $doc.TablesOfContents.Item(1).Update()
        $doc.Repaginate()
        $doc.TablesOfContents.Item(1).UpdatePageNumbers()
        $doc.Save()
        $doc.ExportAsFixedFormat([System.IO.Path]::ChangeExtension($env:REPORT_PATH,'.pdf'),17)
        Write-Output $doc.ComputeStatistics(2)
    } finally { $doc.Close([ref]0) }
} finally { $w.Quit([ref]0) }
"""
    import os
    subprocess.run(['powershell.exe','-NoProfile','-NonInteractive','-Command',command],
                   env={**os.environ,'REPORT_PATH':str(target)},check=True,timeout=90)
check=Document(target)
assert len(check.sections)==3 and len(check.tables)>=6
assert not any('QPSK' in p.text for p in check.paragraphs)
print(target.name,len(check.paragraphs),'paragraphs',len(check.inline_shapes),'inline figures')
