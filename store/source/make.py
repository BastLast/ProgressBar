"""Draws the images of the store listing from real screens of the game: python3 store/source/make.py
Needs Google Chrome. The bar at the bottom fills up from one image to the next."""
import os,subprocess,tempfile
from concurrent.futures import ThreadPoolExecutor
HERE=os.path.dirname(os.path.abspath(__file__)); STORE=os.path.dirname(HERE); C='/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
def phone(shot,x,y,w,rot=0,extra='',op=1,z=2,css=''):
    return f'<div class="ph" style="left:{x}px;top:{y}px;width:{w}px;height:{w*.45+36:.0f}px;transform:translate(-50%,-50%) rotate({rot}deg) {css};opacity:{op};z-index:{z}"><img src="{shot}.png">{extra}</div>'
def svg(body,z=3): return f'<svg style="z-index:{z}" viewBox="0 0 1920 1080">{body}</svg>'
INK='#0b0b0c'
ST=f'fill="none" stroke="{INK}" stroke-width="16" stroke-linecap="round" stroke-linejoin="round"'
def arc(cx,cy,r,a0,a1):
    import math
    p=lambda a:(cx+r*math.cos(math.radians(a)),cy+r*math.sin(math.radians(a)))
    (x0,y0),(x1,y1)=p(a0),p(a1)
    return f'<path d="M{x0:.0f} {y0:.0f}A{r} {r} 0 {int(abs(a1-a0)>180)} {int(a1>a0)} {x1:.0f} {y1:.0f}" {ST}/>'
def scenes(l):
    fr=l=='fr'; t=lambda a,b:a if fr else b
    hand='<path d="M0 0c-22 0-34 16-34 36v190l-44-40c-20-18-46-14-58 4-10 15-6 32 6 46l108 128c20 24 44 36 78 36h72c66 0 104-44 104-108V170c0-22-14-36-32-36s-30 12-32 28c-2-22-16-36-34-36s-32 12-34 32c-2-22-16-34-34-34s-30 12-32 30V36C34 16 22 0 0 0z" fill="#fff" stroke="#0b0b0c" stroke-width="14" stroke-linejoin="round"/>'
    return [
     ('#FFD23F',t('Une barre.<br>36 façons de la remplir.','One bar.<br>36 ways to fill it.'),phone('menu-'+l,960,730,1230,-4),''),
     ('#FF6B5E',t('Secouez-le.','Shake it.'),phone('18',900,640,1200,-12,op=.22,z=1)+phone('18',1020,640,1200,8,op=.22,z=1)+phone('18',960,640,1200,-3),svg(arc(960,640,760,160,200)+arc(960,640,840,166,194)+arc(960,640,760,-20,20)+arc(960,640,840,-14,14))),
     ('#4CC9F0',t('Retournez-le.','Turn it over.'),phone('27',930,660,1200,0,css='perspective(1700px) rotateX(38deg) rotateZ(-8deg)'),svg(f'<path d="M1640 880C1810 770 1820 550 1680 430" {ST}/><path d="M1770 426L1674 424L1682 520" {ST}/>')),
     ('#7AE582',t('Branchez-le.','Plug it in.'),phone('14',780,640,1220,-4),svg(f'<path d="M1920 900C1800 950 1720 790 1640 690S1530 585 1490 592" fill="none" stroke="{INK}" stroke-width="30" stroke-linecap="round"/><g transform="translate(1424 598) rotate(-4)"><rect x="0" y="-34" width="96" height="68" rx="16" fill="{INK}"/></g><path d="M1500 420L1440 510H1500L1450 600" transform="translate(180 -130)" {ST}/>')),
     ('#C49BFF',t('Crochetez le cadenas.','Pick the padlock.'),phone('13',960,640,1330,3),svg(f'<g transform="translate(1010 850) rotate(-14) scale(.8)">{hand}</g>',4)),
     ('#FF9F45',t('Méfiez-vous de celle-ci.','Do not trust this one.'),phone('34',960,640,1330,-3),svg(f'<g transform="translate(1540 850) rotate(8)"><rect x="-260" y="-105" width="520" height="190" rx="95" fill="#fff" stroke="{INK}" stroke-width="16"/><text text-anchor="middle" y="28" font-size="120" fill="{INK}">100 % ?</text></g>',4)),
     ('#FF8FC7',t('Fermez les yeux.','Close your eyes.'),phone('35',960,640,1200,0),svg(''.join(f'<path d="M{x} 470q{s*46} 45 0 90t0 90t0 90t0 90" {ST}/>' for x,s in((290,-1),(200,-1),(1630,1),(1720,1))))),
     ('#F4F1EA',t('Ou ne faites rien du tout.','Or do nothing at all.'),phone('20',960,640,1330,2),svg(f'<g transform="translate(1500 800)"><g transform="rotate(-18) scale(.62) translate(-30 -150)">{hand}</g><circle r="190" fill="none" stroke="#FF3B30" stroke-width="34"/><path d="M-134 -134L134 134" stroke="#FF3B30" stroke-width="34"/></g>',4)),
    ]
CSS='''@font-face{font-family:I;src:url(inter.woff2)}*{box-sizing:border-box;margin:0}body{width:1920px;height:1080px;overflow:hidden;font-family:I;font-weight:800;color:#0b0b0c;position:relative}
h1{position:absolute;top:70px;left:0;right:0;text-align:center;font-size:116px;line-height:1.02;letter-spacing:-5px;z-index:5}
.ph{position:absolute;background:#0b0b0c;border-radius:62px;padding:18px;box-shadow:0 34px 0 -6px #0b0b0c22}.ph img{width:100%;height:100%;display:block;border-radius:46px;object-fit:cover}
svg{position:absolute;inset:0;width:1920px;height:1080px;font-family:I;letter-spacing:-6px}
.b{position:absolute;left:0;right:0;bottom:0;height:34px;background:#0b0b0c2e;z-index:9}.b i{display:block;height:100%;background:#0b0b0c}'''
def render(work,out,html,w,h):
    page=tempfile.mkdtemp(dir=work)
    with open(page+'/page.html','w') as file: file.write(f'<!doctype html><meta charset=utf-8><base href="file://{HERE}/"><style>{CSS}</style>{html}')
    subprocess.run([C,'--headless=new','--disable-gpu','--hide-scrollbars','--allow-file-access-from-files',f'--user-data-dir={page}/profile',f'--window-size={w},{h}','--virtual-time-budget=2000',f'--screenshot={out}',f'file://{page}/page.html'],capture_output=True,timeout=50,check=True)

jobs=[]
for l,folder,name,feature in(('fr','fr-FR','capture','presentation'),('en','en-US','screenshot','feature')):
    for i,(bg,ti,ph,ex) in enumerate(scenes(l),1):
        jobs.append((f'{STORE}/{folder}/{name}-{i}.png',f'<body style="background:{bg}"><h1>{ti}</h1>{ph}{ex}<div class=b><i style="width:{i*12.5}%"></i></div>',1920,1080))
    f='36 façons de la remplir.' if l=='fr' else '36 ways to fill it.'
    jobs.append((f'{STORE}/{folder}/{feature}.png',f'<body style="background:#FFD23F;width:1024px;height:500px"><div style="position:absolute;left:56px;top:128px;font-size:84px;letter-spacing:-4px">Progressbar</div><div style="position:absolute;left:60px;top:254px;width:440px;height:26px;background:#0b0b0c2e"><i style="display:block;width:72%;height:100%;background:#0b0b0c"></i></div><div style="position:absolute;left:58px;top:308px;font-size:36px;letter-spacing:-1.5px">{f}</div>{phone("18",860,250,540,-15,op=.22,z=1)}{phone("18",860,250,540,-3)}',1024,500))
with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as work, ThreadPoolExecutor(4) as pool:
    list(pool.map(lambda job:render(work,*job),jobs))
