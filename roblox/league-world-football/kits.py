from PIL import Image, ImageDraw
import math, os
E='/tmp/claude-0/-home-user-arena-skill/575363aa-59e7-5ace-825b-eb0f9b4fbc30/scratchpad/escudos/'
OUT='saida/imagens/'
def h(x): return tuple(int(x[i:i+2],16) for i in (0,2,4))+(255,)
T={
 'city':dict(base='98C6EB',trim='1C214F',pat='plain',shorts='FFFFFF',socks='1C214F',crest='city'),
 'palmeira':dict(base='035F30',trim='FFFFFF',pat='plain',shorts='FFFFFF',socks='035F30',crest='palmeira'),
 'paris':dict(base='1A2B8C',trim='D8232A',pat='band',band='D8232A',edge='FFFFFF',bw=0.38,shorts='1A2B8C',socks='1A2B8C',crest='paris'),
 'madrid':dict(base='FFFFFF',trim='C99A2E',pat='plain',shorts='FFFFFF',socks='FFFFFF',crest='madrid'),
 'inter':dict(base='0A5BC4',trim='111111',pat='stripes',c2='111111',n=7,shorts='111111',socks='111111',crest='inter'),
 'bayern':dict(base='DC052D',trim='FFFFFF',pat='pin',c2='B0001F',shorts='DC052D',socks='DC052D',crest='bayern'),
 'ajax':dict(base='FFFFFF',trim='C8102E',pat='band',band='C8102E',edge=None,bw=0.42,shorts='FFFFFF',socks='FFFFFF',crest='ajax'),
 'lask':dict(base='FFFFFF',trim='FFDD00',pat='stripes',c2='111111',n=9,sleeve='FFDD00',shorts='FFFFFF',socks='FFFFFF',crest='lask'),
 'river':dict(base='FFFFFF',trim='111111',pat='sash',band='E30613',shorts='111111',socks='FFFFFF',crest='river'),
 'montevideo':dict(base='FFE517',trim='111111',pat='stripes',c2='111111',n=5,shorts='111111',socks='FFD700',crest='montevideo'),
 'toluca':dict(base='ED1C24',trim='FFFFFF',pat='plain',shorts='ED1C24',socks='ED1C24',crest='toluca'),
 'miami':dict(base='FFB0C0',trim='111111',pat='pin',c2='F7CBD6',shorts='FFB0C0',socks='FFB0C0',crest='miami'),
 'whitecaps':dict(base='FFFFFF',trim='001F5E',pat='sides',band='001F5E',shorts='001F5E',socks='FFFFFF',crest='whitecaps'),
 'santos':dict(base='FFFFFF',trim='111111',pat='plain',shorts='FFFFFF',socks='FFFFFF',crest='santos'),
 'barcelona':dict(base='1D3F9E',trim='EDBB00',pat='stripes',c2='A50044',n=7,shorts='05003B',socks='05003B',crest='barcelona'),
 'liverpool':dict(base='C8102E',trim='FFFFFF',pat='plain',shorts='C8102E',socks='C8102E',crest='liverpool'),
 'flamengo':dict(base='E30613',trim='111111',pat='hoops',c2='111111',shorts='FFFFFF',socks='E30613',crest='flamengo'),
 'boca':dict(base='0A2A7A',trim='F5C400',pat='hband',band='F5C400',shorts='0A2A7A',socks='0A2A7A',crest='boca'),
 'atlanta':dict(base='E3C77D',trim='8A6D2A',pat='stripes',c2='D8283A',n=7,shorts='111111',socks='111111',crest='atlanta'),
 'mirassol':dict(base='FFF200',trim='007A3D',pat='plain',shorts='FFF200',socks='FFF200',crest='mirassol'),
 'ahli':dict(base='008456',trim='FFFFFF',pat='plain',shorts='FFFFFF',socks='008456',crest='ahli'),
 'sundowns':dict(base='FFE000',trim='1F8A3C',pat='plain',shorts='1A3FA0',socks='FFFFFF',crest='sundowns'),
 'auckland':dict(base='0C1F5E',trim='2B4FB8',pat='stripes',c2='050505',n=7,shorts='050505',socks='050505',crest='auckland'),
}
TORSO={'U':(231,8,128,64),'F':(231,74,128,128),'D':(231,204,128,64),'L':(165,74,64,128),'R':(361,74,64,128),'B':(427,74,128,128)}
ARMS=[(217,289,64,64,'U'),(217,485,64,64,'D'),(19,355,64,128,'S'),(85,355,64,128,'S'),(151,355,64,128,'S'),(217,355,64,128,'S'),
      (308,289,64,64,'U'),(308,485,64,64,'D'),(308,355,64,128,'S'),(374,355,64,128,'S'),(440,355,64,128,'S'),(506,355,64,128,'S')]

def face(d,x,y,w,hh,k,t,front):
    b=h(t['base']); d.rectangle((x,y,x+w-1,y+hh-1),fill=b)
    p=t['pat']
    if p=='stripes':
        n=t['n']; sw=w/n
        for i in range(n):
            if i%2==1: d.rectangle((x+i*sw,y,x+(i+1)*sw-1,y+hh-1),fill=h(t['c2']))
    elif p=='pin':
        for xx in range(x+6,x+w,10): d.rectangle((xx,y,xx+1,y+hh-1),fill=h(t['c2']))
    elif p=='band' and k in('F','B','U','D'):
        bw=w*t['bw']; cx=x+w/2
        if t.get('edge'): d.rectangle((cx-bw/2-4,y,cx+bw/2+3,y+hh-1),fill=h(t['edge']))
        d.rectangle((cx-bw/2,y,cx+bw/2-1,y+hh-1),fill=h(t['band']))
    elif p=='sash' and k=='F':
        d.polygon([(x,y),(x+34,y),(x+w,y+hh-34),(x+w,y+hh),(x+w-34,y+hh),(x,y+34)],fill=h(t['band']))
    elif p=='sash' and k=='B':
        d.polygon([(x+w,y),(x+w-34,y),(x,y+hh-34),(x,y+hh),(x+34,y+hh),(x+w,y+34)],fill=h(t['band']))
    elif p=='hoops':
        for i,yy in enumerate(range(y,y+hh,16)):
            if i%2==1: d.rectangle((x,yy,x+w-1,min(yy+15,y+hh-1)),fill=h(t['c2']))
    elif p=='hband' and k in ('F','B','L','R'):
        d.rectangle((x,y+44,x+w-1,y+76),fill=h(t['band']))
    elif p=='sides' and k in ('L','R'):
        d.rectangle((x,y,x+w-1,y+hh-1),fill=h(t['band']))
    elif p=='sides' and k in ('F','B'):
        d.rectangle((x,y,x+10,y+hh-1),fill=h(t['band'])); d.rectangle((x+w-11,y,x+w-1,y+hh-1),fill=h(t['band']))

def shirt(tid,t):
    im=Image.new('RGBA',(585,559),(0,0,0,0)); d=ImageDraw.Draw(im)
    for k,(x,y,w,hh) in TORSO.items(): face(d,x,y,w,hh,k,t,k=='F')
    # gola
    fx,fy,fw,fh=TORSO['F']; d.polygon([(fx+44,fy),(fx+84,fy),(fx+64,fy+18)],fill=h(t['trim']))
    bx,by,bw,bh=TORSO['B']; d.rectangle((bx+40,by,bx+88,by+5),fill=h(t['trim']))
    # mangas curtas
    sl=h(t.get('sleeve',t['base']))
    for (x,y,w,hh,k) in ARMS:
        if k=='U': d.rectangle((x,y,x+w-1,y+hh-1),fill=sl)
        elif k=='S':
            d.rectangle((x,y,x+w-1,y+52),fill=sl)
            d.rectangle((x,y+48,x+w-1,y+52),fill=h(t['trim']))
    # escudo no peito (lado esquerdo de quem veste = direita na imagem)
    try:
        c=Image.open(E+t['crest']+'.png').convert('RGBA').resize((34,34),Image.LANCZOS)
        im.alpha_composite(c,(fx+fw-50,fy+18))
    except Exception as e: print('sem escudo',tid,e)
    im.save(OUT+'camisa_'+tid+'.png')

def pants(tid,t):
    im=Image.new('RGBA',(585,559),(0,0,0,0)); d=ImageDraw.Draw(im)
    sh=h(t['shorts']); so=h(t['socks'])
    for k,(x,y,w,hh) in TORSO.items():
        if k in('D','L','R','F','B'):
            yy=y if k=='D' else y+hh-50
            d.rectangle((x,yy,x+w-1,y+hh-1),fill=sh)
    for (x,y,w,hh,k) in ARMS:
        if k=='U': d.rectangle((x,y,x+w-1,y+hh-1),fill=sh)
        elif k=='D': d.rectangle((x,y,x+w-1,y+hh-1),fill=so)
        else:
            d.rectangle((x,y,x+w-1,y+56),fill=sh)
            d.rectangle((x,y+64,x+w-1,y+hh-1),fill=so)
            d.rectangle((x,y+64,x+w-1,y+70),fill=h(t['trim']) if t['socks']!=t['trim'] else sh)
    im.save(OUT+'calcao_'+tid+'.png')

for tid,t in T.items():
    shirt(tid,t); pants(tid,t)
    Image.open(E+t['crest']+'.png').save(OUT+'escudo_'+tid+'.png')
# previa
W=Image.new('RGBA',(len(T)*150,330),(60,70,90,255))
for i,tid in enumerate(T):
    s=Image.open(OUT+'camisa_'+tid+'.png'); p=Image.open(OUT+'calcao_'+tid+'.png')
    W.alpha_composite(s.crop((165,74,555,202)).resize((146,48)),(i*150+2,10))
    W.alpha_composite(s.crop((231,74,359,202)).resize((120,120)),(i*150+15,64))
    W.alpha_composite(p.crop((19,355,281,483)).resize((130,64)),(i*150+10,200))
    W.alpha_composite(Image.open(OUT+'escudo_'+tid+'.png').resize((50,50)),(i*150+50,272))
W.save('previa_kits.png')
print(len(os.listdir(OUT)))
