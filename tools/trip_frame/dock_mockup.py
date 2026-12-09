import math
from PIL import Image, ImageDraw, ImageFilter, ImageFont
FRAME=r'C:/AppProject/02.Project/01.FlowWork_260201/flow/assets/images/trip_window_frame.png'
SRC=r'C:/Users/yunyt/AppData/Local/Temp/claude/bb6252fbf7fad84e/733080f9-5b7e-493d-98d1-66ecd9b6a0ac/images/26.png'
S,PX,SY=1.078,15,-1
GL,GR=107*S+PX,578*S+PX; GT,GB=104*S+SY,766*S+SY
TR,TCY=320*S,290*S+SY; BR,BCY=215*S,551*S+SY
def inset(y):
    if y<TCY: d=TCY-y; return TR-math.sqrt(max(TR*TR-d*d,0))
    if y>BCY: d=y-BCY; return BR-math.sqrt(max(BR*BR-d*d,0))
    return 0
def glass_poly():
    L=[];R=[]; y=GT-3
    while y<=GB:
        k=inset(y)
        if GL+k>GR-k: break
        L.append((GL+k-3,y)); R.append((GR-k+3,y)); y+=2
    return L+R[::-1]
# groove = right/bottom glass edge offset outward. right edge points R(y); bottom: param by angle around bottom circle
def groove_pts(off):
    pts=[]
    cx_r=GR-BR; # bottom-right arc center x for y>BCY : x = GR - inset -> circle center (GR-BR, BCY)
    # straight right side from y=0.50H to BCY
    for y in range(int(0.45*916),int(BCY),4): pts.append((GR+off,y))
    for a in range(0,91,2):
        t=math.radians(a); pts.append((cx_r+(BR+off)*math.cos(t), BCY+(BR+off)*math.sin(t)))
    return pts
FW,FH=768,916
OFF=0.072*FW   # groove distance from glass edge (measured: hole .829 -> groove .90)
def arclen_pts(pts):
    d=[0]
    for i in range(1,len(pts)): d.append(d[-1]+math.dist(pts[i],pts[i-1]))
    return d
def at(pts,d,s):
    for i in range(1,len(d)):
        if d[i]>=s:
            f=(s-d[i-1])/(d[i]-d[i-1]); return (pts[i-1][0]+(pts[i][0]-pts[i-1][0])*f, pts[i-1][1]+(pts[i][1]-pts[i-1][1])*f)
    return pts[-1]
def render(expanded,out):
    W,H=1920,1080; sc=850/FH; ox=240; oy=180
    bg=Image.new('RGBA',(W,H),(0,0,0,255))
    # glass content: earth from user screenshot
    src=Image.open(SRC).convert('RGB').crop((150,110,385,440))
    poly=[(ox+x*sc,oy+y*sc) for x,y in glass_poly()]
    xs=[p[0] for p in poly]; ys=[p[1] for p in poly]
    box=(int(min(xs)),int(min(ys)),int(max(xs)),int(max(ys)))
    content=src.resize((box[2]-box[0],box[3]-box[1]))
    mask=Image.new('L',(W,H),0); ImageDraw.Draw(mask).polygon(poly,fill=255)
    layer=Image.new('RGBA',(W,H)); layer.paste(content,(box[0],box[1])); bg.paste(layer,(0,0),mask)
    fr=Image.open(FRAME).convert('RGBA').resize((int(FW*sc),int(FH*sc)),Image.LANCZOS)
    bg.alpha_composite(fr,(int(ox),int(oy)))
    # dock geometry along groove
    g=[(ox+x*sc,oy+y*sc) for x,y in groove_pts(OFF)]; dd=arclen_pts(g)
    s=0.08*FW*sc   # button diameter (app: ~0.08 of frame width)
    # AD anchor: down-left along curve at angle ~40deg on bottom-right arc
    straight=dd[[i for i,p in enumerate(groove_pts(OFF)) if p[1]>=BCY-1][0]]
    anchor=straight+ (math.radians(38)*(BR+OFF)*sc)
    step=s*1.12
    slots=[anchor-step*k for k in range(4)]  # 0=AD,1=sound? order: AD, mute, -, + going up
    dock=Image.new('RGBA',(W,H)); dr=ImageDraw.Draw(dock)
    font=ImageFont.truetype('C:/Windows/Fonts/malgunbd.ttf',int(s*0.36))
    fi=ImageFont.truetype('C:/Windows/Fonts/seguisym.ttf',int(s*0.6))
    alpha=255
    def dense(path):
        out=[path[0]]
        for a,b in zip(path,path[1:]):
            n=max(1,int(math.dist(a,b)))
            out+= [(a[0]+(b[0]-a[0])*i/n, a[1]+(b[1]-a[1])*i/n) for i in range(1,n+1)]
        return out
    def capsule(path, extra_alpha):
        # 한 겹으로: 불투명하게 그린 뒤 레이어 전체에 투명도 → 겹침 자국 없음
        rim=Image.new('RGBA',(W,H)); fill=Image.new('RGBA',(W,H)); shine=Image.new('RGBA',(W,H))
        for img,wd,col in [(rim,s+3,(255,255,255,255)),(fill,s-1,(205,210,217,255))]:
            d=ImageDraw.Draw(img)
            for p in dense(path): r=wd/2; d.ellipse((p[0]-r,p[1]-r,p[0]+r,p[1]+r),fill=col)
        d=ImageDraw.Draw(shine)
        sp=[(x-s*0.18,y) for x,y in path]
        for p in dense(sp): r=s*0.09; d.ellipse((p[0]-r,p[1]-r,p[0]+r,p[1]+r),fill=(255,255,255,255))
        shine=shine.filter(ImageFilter.GaussianBlur(s*0.06))
        out=Image.new('RGBA',(W,H))
        out.alpha_composite(rim.point(lambda v:v) if False else Image.composite(rim,Image.new('RGBA',(W,H)),rim.getchannel('A').point(lambda a:int(a*0.75))))
        out.alpha_composite(Image.composite(fill,Image.new('RGBA',(W,H)),fill.getchannel('A').point(lambda a:int(a*0.72))))
        out.alpha_composite(Image.composite(shine,Image.new('RGBA',(W,H)),shine.getchannel('A').point(lambda a:int(a*0.35))))
        if extra_alpha<1: out.putalpha(out.getchannel('A').point(lambda a:int(a*extra_alpha)))
        return out
    if expanded:
        path=[at(g,dd,anchor - (anchor-slots[-1])*i/60) for i in range(61)]
        dock.alpha_composite(capsule(path,1)); dr=ImageDraw.Draw(dock)
        labels=['AD','🔇','−','+']
        for k,lab in enumerate(labels):
            p=at(g,dd,slots[k])
            col=(28,31,36,240); L=s*0.24; lw=max(2,int(s*0.08))
            if lab in ('+','−'):
                dr.line((p[0]-L,p[1],p[0]+L,p[1]),fill=col,width=lw)
                if lab=='+': dr.line((p[0],p[1]-L,p[0],p[1]+L),fill=col,width=lw)
            else:
                dr.text(p,lab,font=font if lab=='AD' else fi,fill=col,anchor='mm')
    else:
        p=at(g,dd,anchor)
        dock.alpha_composite(capsule([p],0.3)); dr=ImageDraw.Draw(dock)
        dr.text(p,'AD',font=font,fill=(28,31,36,int(240*0.3)),anchor='mm')
    bg.alpha_composite(dock)
    # captions
    t=ImageFont.truetype('C:/Windows/Fonts/malgunbd.ttf',40); t2=ImageFont.truetype('C:/Windows/Fonts/malgun.ttf',26)
    D=ImageDraw.Draw(bg)
    D.text((W/2,55),'시안 '+('② 펼침' if expanded else '① 접힘'),font=t,fill='white',anchor='mm')
    sub=('AD를 누르면 액자 테두리 홈(타원)을 따라 위로 펼쳐짐 — 접으면 아래로 돌아옴' if expanded else 'AD = 액자 오른쪽 아래 곡선 부분(좌하로 이동), 평소 70% 어둡게')
    D.text((W/2,100),sub,font=t2,fill=(200,200,200),anchor='mm')
    # zoom inset (오른쪽)
    p=at(g,dd,anchor); cx,cy=p
    zb=(int(cx-230),int(cy-330),int(cx+80),int(cy+70))
    z=bg.crop(zb); z=z.resize((int(z.width*2.2),int(z.height*2.2)),Image.LANCZOS)
    zx,zy=1150,170
    bg.alpha_composite(z,(zx,zy)); D.rectangle((zx-1,zy-1,zx+z.width,zy+z.height),outline=(255,255,255,140),width=2)
    D.text((zx,zy-40),'확대 (오른쪽 아래 테두리)',font=t2,fill=(190,190,190))
    bg.convert('RGB').save(out)
render(False,'mock_closed.png'); render(True,'mock_open.png')
a=Image.open('mock_closed.png'); b=Image.open('mock_open.png'); c=Image.new('RGB',(1920,2160)); c.paste(a,(0,0)); c.paste(b,(0,1080)); c.resize((960,1080)).save('mock_both.png')
