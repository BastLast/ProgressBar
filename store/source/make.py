"""Draws the images of both store listings from real screens of the games: python3 store/source/make.py [android|iphone|ipad] [fr en de…]
Needs Google Chrome. The bar at the bottom fills up from one image to the next.
The screens are in android/, iphone/ and ipad/, one per level, by the number it was born with: shoot.sh and
shoot-android.sh take them again when a level is redrawn."""
import os,subprocess,sys,tempfile
from concurrent.futures import ThreadPoolExecutor
HERE=os.path.dirname(os.path.abspath(__file__)); STORE=os.path.dirname(HERE); C='/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
INK='#0b0b0c'
# What is said on the eight images, then the words of the banner. None of them gives a level away.
TEXTS={
 'fr':['Remplissez la barre.<br>Personne ne vous dira comment.', 'La barre est pleine.<br>Vous n’avez pas gagné.', 'HARDCORE<br>Une erreur, et la barre casse.', 'Appuyer ne suffira pas.', 'Tout n’est pas à l’écran.', 'Jamais deux fois la même idée.', 'Irez-vous jusqu’au niveau 98 ?', 'Le niveau 101 sera le vôtre.', '100 façons de la remplir.'],
 'en':['Fill the bar.<br>Nobody will tell you how.', 'The bar is full.<br>You have not won.', 'HARDCORE<br>One mistake breaks the bar.', 'Pressing will not be enough.', 'Not everything is on the screen.', 'Never the same idea twice.', 'Will you make it to level 98?', 'Level 101 will be yours.', '100 ways to fill it.'],
 'de':['Füll den Balken.<br>Niemand verrät dir, wie.', 'Der Balken ist voll.<br>Gewonnen hast du nicht.', 'HARDCORE<br>Ein Fehler, und der Balken bricht.', 'Drücken reicht nicht.', 'Nicht alles ist auf dem Bildschirm.', 'Nie zweimal dieselbe Idee.', 'Schaffst du es bis Level 98?', 'Level 101 ist deins.', '100 Arten, ihn zu füllen.'],
 'es':['Llena la barra.<br>Nadie te dirá cómo.', 'La barra está llena.<br>No has ganado.', 'HARDCORE<br>Un error y la barra se rompe.', 'Pulsar no bastará.', 'No todo está en la pantalla.', 'Nunca la misma idea dos veces.', '¿Llegarás al nivel 98?', 'El nivel 101 será el tuyo.', '100 formas de llenarla.'],
 'pt':['Encha a barra.<br>Ninguém vai dizer como.', 'A barra está cheia.<br>Você não venceu.', 'HARDCORE<br>Um erro e a barra quebra.', 'Apertar não vai bastar.', 'Nem tudo está na tela.', 'Nunca a mesma ideia duas vezes.', 'Você chega ao nível 98?', 'O nível 101 será o seu.', '100 jeitos de enchê-la.'],
 'it':['Riempi la barra.<br>Nessuno ti dirà come.', 'La barra è piena.<br>Non hai vinto.', 'HARDCORE<br>Un errore e la barra si spezza.', 'Premere non basterà.', 'Non tutto è sullo schermo.', 'Mai due volte la stessa idea.', 'Arriverai al livello 98?', 'Il livello 101 sarà il tuo.', '100 modi per riempirla.'],
 'nl':['Vul de balk.<br>Niemand vertelt je hoe.', 'De balk is vol.<br>Je hebt niet gewonnen.', 'HARDCORE<br>Eén fout en de balk breekt.', 'Drukken is niet genoeg.', 'Niet alles staat op het scherm.', 'Nooit twee keer hetzelfde idee.', 'Haal jij level 98?', 'Level 101 wordt van jou.', '100 manieren om hem te vullen.'],
 'pl':['Wypełnij pasek.<br>Nikt ci nie powie jak.', 'Pasek jest pełny.<br>To jeszcze nie wygrana.', 'HARDCORE<br>Jeden błąd i pasek pęka.', 'Samo naciskanie nie wystarczy.', 'Nie wszystko jest na ekranie.', 'Nigdy dwa razy ten sam pomysł.', 'Dojdziesz do poziomu 98?', 'Poziom 101 będzie twój.', '100 sposobów, by go wypełnić.'],
 'tr':['Çubuğu doldur.<br>Nasıl, kimse söylemeyecek.', 'Çubuk dolu.<br>Ama kazanmadın.', 'HARDCORE<br>Tek hatada çubuk kırılır.', 'Basmak yetmeyecek.', 'Her şey ekranda değil.', 'Hiçbir fikir tekrarlanmaz.', '98. bölüme varabilecek misin?', '101. bölüm senin olacak.', 'Onu doldurmanın 100 yolu.'],
 'ru':['Заполните полоску.<br>Никто не скажет как.', 'Полоска заполнена.<br>Но вы не победили.', 'HARDCORE<br>Одна ошибка, и полоска сломана.', 'Просто нажимать мало.', 'Не всё видно на экране.', 'Ни одна идея не повторяется.', 'Дойдёте до уровня 98?', 'Уровень 101 будет вашим.', '100 способов её заполнить.'],
 'id':['Penuhi bilahnya.<br>Tak ada yang memberi tahu caranya.', 'Bilahnya sudah penuh.<br>Kamu belum menang.', 'HARDCORE<br>Satu kesalahan, bilahnya patah.', 'Menekan saja tidak cukup.', 'Tidak semuanya ada di layar.', 'Tak pernah ada ide yang sama.', 'Sanggup sampai level 98?', 'Level 101 akan jadi milikmu.', '100 cara mengisinya.'],
 'ja':['バーを満たせ。<br>方法は誰も教えない。', 'バーは満タン。<br>でも、まだ勝っていない。', 'HARDCORE<br>一度のミスで、バーが折れる。', '押すだけでは足りない。', 'すべてが画面の中とは限らない。', '同じアイデアは二度と出ない。', 'レベル98まで行けるか？', 'レベル101は、あなたが作る。', '満たす方法は100通り。'],
 'ko':['바를 채우세요.<br>방법은 아무도 알려 주지 않아요.', '바는 가득 찼어요.<br>아직 이긴 게 아니에요.', 'HARDCORE<br>실수 한 번이면 바가 부러져요.', '누르는 것만으론 부족해요.', '화면 안이 전부가 아니에요.', '같은 아이디어는 두 번 없어요.', '레벨 98까지 갈 수 있을까요?', '레벨 101은 당신이 만들어요.', '채우는 방법은 100가지.'],
 'zh':['填满进度条。<br>没人会告诉你怎么做。', '进度条满了。<br>你还没赢。', 'HARDCORE<br>一次失误，进度条就断。', '光按是不够的。', '答案不全在屏幕上。', '同样的点子绝不出现两次。', '你能闯到第 98 关吗？', '第 101 关，由你来做。', '100 种填满它的方法。'],
}
# The folder of each language on both stores, and how its page is to choose its letters
PLACES={'fr':('fr-FR','fr-FR'),'en':('en-US','en-US'),'de':('de-DE','de-DE'),'es':('es-ES','es-ES'),'pt':('pt-BR','pt-BR'),'it':('it-IT','it'),'nl':('nl-NL','nl-NL'),
 'pl':('pl-PL','pl'),'tr':('tr-TR','tr'),'ru':('ru-RU','ru'),'id':('id','id'),'ja':('ja-JP','ja'),'ko':('ko-KR','ko'),'zh':('zh-CN','zh-Hans')}

class Kind:
    """A device and the images its store wants. Everything is laid out on a stage 1920 wide, scaled to the image."""
    def __init__(self,name,size,stage,ratio,wide,fan,bar):
        # wide: the device alone; fan: how far from the middle the two behind are; bar: how far down the screen the bar is
        self.name,self.size,self.stage,self.ratio,self.wide,self.fan,self.bar=name,size,stage,ratio,wide,fan,bar
    def screen(self,shot,x,y,w,rot=0,z=2,css=''):
        return f'<div class="ph" style="left:{x}px;top:{y:.0f}px;width:{w:.0f}px;height:{(w-36)*self.ratio+36:.0f}px;transform:translate(-50%,-50%) rotate({rot}deg);z-index:{z};{css}"><img src="{self.name}/{shot}.png"></div>'

def broken(k,y,half,thick):
    """The bar of a fall in the HARDCORE mode, as the game breaks it."""
    side=lambda s:f'<path transform="translate({s*26} 0) rotate({s*8})" d="M-6 {-thick}L10 {-thick/4}L-8 {thick/3}L4 {thick}H{s*(half-thick)}A{thick} {thick} 0 0 {int(s<0)} {s*(half-thick)} {-thick}Z" fill="#FF5A36" stroke="{INK}" stroke-width="16" stroke-linejoin="round"/>'
    return f'<svg style="z-index:4" viewBox="0 0 1920 1080"><g transform="translate(960 {y:.0f})">{side(-1)}{side(1)}</g></svg>'

def scenes(k,l):
    """The colours of the ground and of the words, the words and the drawing of each image. The game takes all the room
    the words leave it."""
    s,wide=k.screen,k.wide
    low=k.stage-34-36                                     # where the devices stand
    y=low-((wide-36)*k.ratio+36)/2                        # the middle of one alone
    small=wide*.8; back=low-((small-36)*k.ratio+36)/2
    drawings=[
     s('52',960-k.fan,back-10,small*.9,-7,z=1)+s('84',960+k.fan,back-10,small*.9,7,z=1)+s('71',960,back,small),
     s('34',960,y,wide),
     s('hard-7',960,y,wide,css='box-shadow:0 0 0 5px #FF5A36,0 0 190px 30px #FF3B1Fcc')+broken(k,y+(wide-36)*k.ratio*(k.bar-.5),wide*.44,wide*.021),
     *(s(shot,960,y,wide) for shot in('90','18','73','87')),
     s('workshop-'+l,960,y,wide),
    ]
    embers='radial-gradient(ellipse 75% 70% at 50% 100%,#8a1a08,#2a0703 60%,#120302)'
    grounds=['#FFD23F','#4CC9F0',embers,'#FF8FC7','#FF9F45','#FF6B5E','#C49BFF','#F4F1EA']
    return list(zip(grounds,[INK]*2+['#FF5A36']+[INK]*5,TEXTS[l],drawings))

CSS='''@font-face{font-family:I;src:url(inter.woff2)}@font-face{font-family:I;src:url(inter-latin-ext.woff2);unicode-range:U+100-24F}@font-face{font-family:I;src:url(inter-cyrillic.woff2);unicode-range:U+400-45F}*{box-sizing:border-box;margin:0}body{overflow:hidden;font-family:I;font-weight:800;color:#0b0b0c;position:relative}
.stage{position:absolute;top:0;width:1920px;transform-origin:0 0}
h1{position:absolute;top:0;height:var(--top);display:flex;flex-direction:column;justify-content:center;left:50%;transform:translateX(-50%);white-space:nowrap;text-align:center;font-size:116px;line-height:1.02;letter-spacing:-5px;z-index:5}
.ph{position:absolute;background:#0b0b0c;border-radius:62px;padding:18px;box-shadow:0 34px 0 -6px #0b0b0c22}.ph img{width:100%;height:100%;display:block;border-radius:46px;object-fit:cover}
svg{position:absolute;inset:0;width:1920px;height:1080px;overflow:visible;font-family:I;letter-spacing:-6px}
:lang(ja) h1,:lang(ko) h1,:lang(zh) h1{letter-spacing:-2px;line-height:1.14}
.b{position:absolute;left:0;right:0;bottom:0;z-index:9}.b i{display:block;height:100%}'''
# A line too long for the image is written smaller
FIT='<script>document.fonts.ready.then(()=>document.querySelectorAll("[data-wide]").forEach(e=>{const most=e.dataset.wide,wide=e.scrollWidth;if(wide>most)e.style.fontSize=parseFloat(getComputedStyle(e).fontSize)*most/wide+"px"}))</script>'
def render(work,out,lang,html,w,h):
    page=tempfile.mkdtemp(dir=work)
    with open(page+'/page.html','w') as file: file.write(f'<!doctype html><html lang={lang}><meta charset=utf-8><base href="file://{HERE}/"><style>{CSS}</style>{html}{FIT}')
    os.makedirs(os.path.dirname(out),exist_ok=True)
    subprocess.run([C,'--headless=new','--disable-gpu','--hide-scrollbars','--allow-file-access-from-files',f'--user-data-dir={page}/profile',f'--window-size={w},{h}','--virtual-time-budget=2000',f'--screenshot={out}',f'file://{page}/page.html'],capture_output=True,timeout=50,check=True)

KINDS=[
 Kind('android',(1920,1080),1080,.45,1480,420,.41),
 # The sizes Apple wants: iPhone 6.9 inches, iPad 13 inches.
 Kind('iphone',(2868,1320),1080,1320/2868,1480,420,.41),
 Kind('ipad',(2752,2064),1440,.75,1360,440,.41),
]
def name(kind,l,i):
    """The listing in French is the eldest, and has names of its own."""
    play,apple=PLACES[l]
    if kind!='android': return f'appstore/images/{apple}/{kind}-{i}.png'
    return f'{play}/'+(('presentation' if l=='fr' else 'feature') if i==0 else ('capture-' if l=='fr' else 'screenshot-')+str(i))+'.png'

wanted=[k.name for k in KINDS if k.name in sys.argv[1:]]; spoken=[l for l in TEXTS if l in sys.argv[1:]]
jobs=[]
for k in KINDS:
    if wanted and k.name not in wanted: continue
    (w,h),scale=k.size,k.size[1]/k.stage
    for l in TEXTS:
        if spoken and l not in spoken: continue
        for i,(ground,ink,title,drawing) in enumerate(scenes(k,l),1):
            jobs.append((f'{STORE}/{name(k.name,l,i)}',l,f'<body style="background:{ground};width:{w}px;height:{h}px"><div class=stage style="left:{(w-1920*scale)/2:.1f}px;height:{k.stage}px;--top:{k.stage-70-((k.wide-36)*k.ratio+36):.0f}px;transform:scale({scale})"><h1 data-wide=1780 style="color:{ink}">{title}</h1>{drawing}</div><div class=b style="height:{34*scale:.0f}px;background:{ink}2e"><i style="width:{i*12.5}%;background:{ink}"></i></div>',w,h))
        if k.name=='android':
            jobs.append((f'{STORE}/{name(k.name,l,0)}',l,f'<body style="background:#FFD23F;width:1024px;height:500px"><div style="position:absolute;left:56px;top:128px;font-size:84px;letter-spacing:-4px">Progressbar</div><div style="position:absolute;left:60px;top:254px;width:440px;height:26px;background:#0b0b0c2e"><i style="display:block;width:72%;height:100%;background:#0b0b0c"></i></div><div data-wide=450 style="position:absolute;left:58px;top:308px;font-size:36px;letter-spacing:-1.5px;white-space:nowrap">{TEXTS[l][8]}</div>{k.screen("71",900,250,700,-5)}',1024,500))
with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as work, ThreadPoolExecutor(4) as pool:
    list(pool.map(lambda job:render(work,*job),jobs))
