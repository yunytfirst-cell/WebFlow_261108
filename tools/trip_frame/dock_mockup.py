# Trip URL 유리 버튼 시안: 사용자 캡처 위에 현재 액자 그대로 + 오른쪽 아래 홈(타원)을 따라 접힘/펼침 2장
# 실행: python tools/trip_frame/dock_mockup.py  → 현재 폴더에 mock2_closed.png, mock2_open.png
import math
from PIL import Image, ImageDraw, ImageFilter, ImageFont
FRAME=r'C:/AppProject/02.Project/01.FlowWork_260201/flow/assets/images/trip_window_frame.png'
SRC=r'C:/Users/yunyt/AppData/Local/Temp/claude/bb6252fbf7fad84e/733080f9-5b7e-493d-98d1-66ecd9b6a0ac/images/26.png'  # 사용자 화면 캡처(570x707)
K=3                                   # 렌더 배율
src=Image.open(SRC).convert('RGBA')
fr1=Image.open(FRAME).convert('RGBA').resize((376,448),Image.LANCZOS)
clean=Image.new('RGBA',src.size,(0,0,0,255)); clean.alpha_composite(fr1,(74,47))
m=Image.new('L',src.size,0); px=src.load(); mp=m.load()     # 사용자 빨간 화살표 표시 지우기
for y in range(300,520):
    for x in range(330,480):
        r,g,bb,_=px[x,y]
        if r>35 and r>g*1.3 and r>bb*1.3: mp[x,y]=255
m=m.filter(ImageFilter.MaxFilter(5))
src=Image.composite(clean,src,m); src.alpha_composite(fr1,(74,47))   # 예전 AD도 현재 액자로 덮음
base=src.resize((src.width*K,src.height*K),Image.LANCZOS)
CX,CY,R=273,337,146                   # 26.png에서 잰 오른쪽 아래 홈(타원) 중심·반지름
def at(deg):
    if deg>=0: t=math.radians(deg); return ((CX+R*math.cos(t))*K,(CY+R*math.sin(t))*K)
    return ((CX+R)*K,(CY+math.radians(deg)*R)*K)
S=28*K; STEP_DEG=math.degrees(S*1.12/(R*K)); CENTER=40
def capsule(W,H,path,alpha):
    rim=Image.new('RGBA',(W,H)); fill=Image.new('RGBA',(W,H)); shine=Image.new('RGBA',(W,H))
    for img,wd,col in [(rim,S+3*K,(255,255,255,255)),(fill,S-K,(205,210,217,255))]:
        d=ImageDraw.Draw(img)
        for p in path: r=wd/2; d.ellipse((p[0]-r,p[1]-r,p[0]+r,p[1]+r),fill=col)
    d=ImageDraw.Draw(shine)
    for p in path: r=S*0.09; q=(p[0]-S*0.18,p[1]-S*0.05); d.ellipse((q[0]-r,q[1]-r,q[0]+r,q[1]+r),fill=(255,255,255,255))
    shine=shine.filter(ImageFilter.GaussianBlur(S*0.06))
    out=Image.new('RGBA',(W,H)); e=Image.new('RGBA',(W,H))
    for img,a in [(rim,0.75),(fill,0.72),(shine,0.35)]:
        out.alpha_composite(Image.composite(img,e,img.getchannel('A').point(lambda v:int(v*a))))
    if alpha<1: out.putalpha(out.getchannel('A').point(lambda v:int(v*alpha)))
    return out
def render(expanded,out):
    img=base.copy(); W,H=img.size
    font=ImageFont.truetype('C:/Windows/Fonts/malgunbd.ttf',int(S*0.36))
    fi=ImageFont.truetype('C:/Windows/Fonts/seguisym.ttf',int(S*0.55))
    if expanded:
        angs=[CENTER+STEP_DEG*(k-1.5) for k in range(4)]
        path=[at(angs[0]+(angs[-1]-angs[0])*i/400) for i in range(401)]
        img.alpha_composite(capsule(W,H,path,1)); dr=ImageDraw.Draw(img)
        for lab,a in zip(['AD','🔇','−','+'],angs):
            p=at(a); col=(28,31,36,240); L=S*0.22; lw=int(S*0.08)
            if lab in '+−':
                dr.line((p[0]-L,p[1],p[0]+L,p[1]),fill=col,width=lw)
                if lab=='+': dr.line((p[0],p[1]-L,p[0],p[1]+L),fill=col,width=lw)
            else: dr.text(p,lab,font=font if lab=='AD' else fi,fill=col,anchor='mm')
    else:
        p=at(CENTER); img.alpha_composite(capsule(W,H,[p],0.3))
        ImageDraw.Draw(img).text(p,'AD',font=font,fill=(28,31,36,72),anchor='mm')
    page=Image.new('RGBA',(1920,1080),(14,16,20,255)); D=ImageDraw.Draw(page)
    t=ImageFont.truetype('C:/Windows/Fonts/malgunbd.ttf',40); t2=ImageFont.truetype('C:/Windows/Fonts/malgun.ttf',24)
    full=img.resize((int(W*940/H),940),Image.LANCZOS); page.alpha_composite(full,(90,110))
    zb=(300*K,335*K,470*K,525*K); z=img.crop(zb); z=z.resize((int(z.width*1.55),int(z.height*1.55)),Image.LANCZOS)
    zx,zy=1000,130; page.alpha_composite(z,(zx,zy)); D.rectangle((zx-2,zy-2,zx+z.width+1,zy+z.height+1),outline=(255,255,255,120),width=2)
    D.text((90,55),'시안 '+('② 펼침' if expanded else '① 접힘'),font=t,fill='white',anchor='lm')
    D.text((zx,zy-30),'확대: 액자 오른쪽 아래 홈(타원)',font=t2,fill=(180,180,180),anchor='lm')
    page.convert('RGB').save(out)
render(False,'mock2_closed.png'); render(True,'mock2_open.png')
print(STEP_DEG)
