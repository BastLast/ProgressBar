"""Draws the images of both store listings from real screens of the games: python3 store/source/make.py [android|iphone|ipad]
Needs Google Chrome. The bar at the bottom fills up from one image to the next.
The screens are in android/, iphone/ and ipad/, one per level, by the number it was born with."""
import math,os,subprocess,sys,tempfile
from concurrent.futures import ThreadPoolExecutor
HERE=os.path.dirname(os.path.abspath(__file__)); STORE=os.path.dirname(HERE); C='/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
INK='#0b0b0c'
ST=f'fill="none" stroke="{INK}" stroke-width="16" stroke-linecap="round" stroke-linejoin="round"'
HAND='<path d="M0 0c-22 0-34 16-34 36v190l-44-40c-20-18-46-14-58 4-10 15-6 32 6 46l108 128c20 24 44 36 78 36h72c66 0 104-44 104-108V170c0-22-14-36-32-36s-30 12-32 28c-2-22-16-36-34-36s-32 12-34 32c-2-22-16-34-34-34s-30 12-32 30V36C34 16 22 0 0 0z" fill="#fff" stroke="#0b0b0c" stroke-width="14" stroke-linejoin="round"/>'
TEXTS={
 'fr':['Une barre.<br>100 façons de la remplir.','Secouez-le.','Retournez-le.','Profitez de la pluie.','Méfiez-vous de celle-ci.','Négociez avec le chat.','Marquez un panier.','Ou ne faites rien du tout.','Non.'],
 'en':['One bar.<br>100 ways to fill it.','Shake it.','Turn it over.','Make the most of the rain.','Do not trust this one.','Negotiate with the cat.','Score a basket.','Or do nothing at all.','No.'],
}

class Kind:
    """A device and the images its store wants. Everything is laid out on a stage 1920 wide, scaled to the image."""
    def __init__(self,name,size,stage,ratio,big,middle,low,throw):
        # big: how much larger the device is than on Android; middle and low: how much lower its middle and its bottom are
        self.name,self.size,self.stage,self.ratio,self.big,self.middle,self.low,self.throw=name,size,stage,ratio,big,middle,low,throw
    def screen(self,shot,x,y,w,rot=0,extra='',op=1,z=2,css=''):
        w*=self.big
        return f'<div class="ph" style="left:{x}px;top:{y+self.middle}px;width:{w:.0f}px;height:{(w-36)*self.ratio+36:.0f}px;transform:translate(-50%,-50%) rotate({rot}deg) {css};opacity:{op};z-index:{z}"><img src="{self.name}/{shot}.png">{extra}</div>'

def svg(body,down=0,z=3): return f'<svg style="z-index:{z}" viewBox="0 0 1920 1080"><g transform="translate(0 {down})">{body}</g></svg>'
def arc(cx,cy,r,a0,a1):
    p=lambda a:(cx+r*math.cos(math.radians(a)),cy+r*math.sin(math.radians(a)))
    (x0,y0),(x1,y1)=p(a0),p(a1)
    return f'<path d="M{x0:.0f} {y0:.0f}A{r} {r} 0 {int(abs(a1-a0)>180)} {int(a1>a0)} {x1:.0f} {y1:.0f}" {ST}/>'
def bubble(x,y,turn,wide,text,tail=False):
    """A pill with words, and a tail when someone says them: the outlines first, then the whites, so that they merge."""
    shape=f'<rect x="{-wide/2}" y="-105" width="{wide}" height="190" rx="95"/>'+('<path d="M-110 60L-215 165L0 60z"/>' if tail else '')
    return f'<g transform="translate({x} {y}) rotate({turn})"><g stroke="{INK}" stroke-width="26" stroke-linejoin="round">{shape}</g><g fill="#fff">{shape}</g><text text-anchor="middle" y="28" font-size="120" fill="{INK}">{text}</text></g>'

def scenes(k,l):
    """The colour, the words and the drawing of each image."""
    t,s,m,b=TEXTS[l],k.screen,k.middle,k.low
    # The way of the ball, in thousandths of the screen
    (x0,y0),(x1,y1),top=k.throw; high=1000*k.ratio
    way=f'<svg class="in" viewBox="0 0 1000 {high:.0f}"><path d="M{x0} {y0}C{x0+(x1-x0)*.25:.0f} {top} {x1-20} {top-10} {x1} {y1}" fill="none" stroke="#fff" stroke-width="9" stroke-linecap="round" stroke-dasharray="1 24"/></svg>'
    rain=''.join(f'<path d="M{x} {y}v{h}" {ST}/>' for x,y,h in((90,330,70),(190,520,60),(80,720,80),(215,860,50),(1830,350,70),(1725,560,60),(1845,760,80),(1705,880,50)))
    drawings=[
     s('menu-'+l,960,730,1230,-4),
     s('18',900,640,1200,-12,op=.22,z=1)+s('18',1020,640,1200,8,op=.22,z=1)+s('18',960,640,1200,-3)+svg(arc(960,640,760,160,200)+arc(960,640,840,166,194)+arc(960,640,760,-20,20)+arc(960,640,840,-14,14),m),
     s('27',930,660,1200,css='perspective(1700px) rotateX(38deg) rotateZ(-8deg)')+svg(f'<path d="M1640 880C1810 770 1820 550 1680 430" {ST}/><path d="M1770 426L1674 424L1682 520" {ST}/>',m),
     s('53',960,640,1250,-3)+svg(rain,m),
     s('34',960,640,1330,-3)+svg(bubble(1540,850,8,520,'100 % ?' if l=='fr' else '100%?'),b,4),
     s('97',960,640,1330,3)+svg(bubble(1500,560,-8,360,t[8],True),m,4),
     s('60',960,640,1330,-3,extra=way),
     s('20',960,640,1330,2)+svg(f'<g transform="translate(1500 800)"><g transform="rotate(-18) scale(.62) translate(-30 -150)">{HAND}</g><circle r="190" fill="none" stroke="#FF3B30" stroke-width="34"/><path d="M-134 -134L134 134" stroke="#FF3B30" stroke-width="34"/></g>',b,4),
    ]
    return list(zip(['#FFD23F','#FF6B5E','#4CC9F0','#7AE582','#FF9F45','#C49BFF','#FF8FC7','#F4F1EA'],t,drawings))

CSS='''@font-face{font-family:I;src:url(inter.woff2)}*{box-sizing:border-box;margin:0}body{overflow:hidden;font-family:I;font-weight:800;color:#0b0b0c;position:relative}
.stage{position:absolute;top:0;width:1920px;transform-origin:0 0}
h1{position:absolute;top:70px;left:-200px;right:-200px;text-align:center;font-size:116px;line-height:1.02;letter-spacing:-5px;z-index:5}
.ph{position:absolute;background:#0b0b0c;border-radius:62px;padding:18px;box-shadow:0 34px 0 -6px #0b0b0c22}.ph img{width:100%;height:100%;display:block;border-radius:46px;object-fit:cover}
svg{position:absolute;inset:0;width:1920px;height:1080px;overflow:visible;font-family:I;letter-spacing:-6px}
.ph svg.in{left:18px;top:18px;width:calc(100% - 36px);height:calc(100% - 36px)}
.b{position:absolute;left:0;right:0;bottom:0;background:#0b0b0c2e;z-index:9}.b i{display:block;height:100%;background:#0b0b0c}'''
def render(work,out,html,w,h):
    page=tempfile.mkdtemp(dir=work)
    with open(page+'/page.html','w') as file: file.write(f'<!doctype html><meta charset=utf-8><base href="file://{HERE}/"><style>{CSS}</style>{html}')
    os.makedirs(os.path.dirname(out),exist_ok=True)
    subprocess.run([C,'--headless=new','--disable-gpu','--hide-scrollbars','--allow-file-access-from-files',f'--user-data-dir={page}/profile',f'--window-size={w},{h}','--virtual-time-budget=2000',f'--screenshot={out}',f'file://{page}/page.html'],capture_output=True,timeout=50,check=True)

KINDS=[
 Kind('android',(1920,1080),1080,.45,1,0,0,((226,120),(535,56),20)),
 # The sizes Apple wants: iPhone 6.9 inches, iPad 13 inches
 Kind('iphone',(2868,1320),1080,1320/2868,1,0,0,((300,325),(534,60),0)),
 Kind('ipad',(2752,2064),1440,.75,.92,200,320,((300,560),(534,95),20)),
]
NAMES={('android','fr'):'fr-FR/capture-{}.png',('android','en'):'en-US/screenshot-{}.png',
 ('iphone','fr'):'appstore/images/fr-FR/iphone-{}.png',('iphone','en'):'appstore/images/en-US/iphone-{}.png',
 ('ipad','fr'):'appstore/images/fr-FR/ipad-{}.png',('ipad','en'):'appstore/images/en-US/ipad-{}.png'}

jobs=[]
for k in KINDS:
    if sys.argv[1:] and k.name not in sys.argv[1:]: continue
    (w,h),scale=k.size,k.size[1]/k.stage
    for l in('fr','en'):
        for i,(ground,title,drawing) in enumerate(scenes(k,l),1):
            jobs.append((f'{STORE}/{NAMES[k.name,l].format(i)}',f'<body style="background:{ground};width:{w}px;height:{h}px"><div class=stage style="left:{(w-1920*scale)/2:.1f}px;height:{k.stage}px;transform:scale({scale})"><h1>{title}</h1>{drawing}</div><div class=b style="height:{34*scale:.0f}px"><i style="width:{i*12.5}%"></i></div>',w,h))
        if k.name=='android':
            words='100 façons de la remplir.' if l=='fr' else '100 ways to fill it.'
            jobs.append((f'{STORE}/'+('fr-FR/presentation.png' if l=='fr' else 'en-US/feature.png'),f'<body style="background:#FFD23F;width:1024px;height:500px"><div style="position:absolute;left:56px;top:128px;font-size:84px;letter-spacing:-4px">Progressbar</div><div style="position:absolute;left:60px;top:254px;width:440px;height:26px;background:#0b0b0c2e"><i style="display:block;width:72%;height:100%;background:#0b0b0c"></i></div><div style="position:absolute;left:58px;top:308px;font-size:36px;letter-spacing:-1.5px">{words}</div>{k.screen("18",860,250,540,-15,op=.22,z=1)}{k.screen("18",860,250,540,-3)}',1024,500))
with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as work, ThreadPoolExecutor(4) as pool:
    list(pool.map(lambda job:render(work,*job),jobs))
