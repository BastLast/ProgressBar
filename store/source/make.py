"""Draws the images of both store listings from real screens of the games: python3 store/source/make.py [android|iphone|ipad] [fr en de…]
Needs Google Chrome and Pillow. As on the site of the game, each image is a bar, which fills up from one to the next: the words
change colour where it stops. The levels shown are the plainest ones.
The screens are in android/, iphone/ and ipad/, one per level, by the number it was born with: shoot.sh and
shoot-android.sh take them again when a level is redrawn."""
import os,subprocess,sys,tempfile
from concurrent.futures import ThreadPoolExecutor
from PIL import Image
HERE=os.path.dirname(os.path.abspath(__file__)); STORE=os.path.dirname(HERE); C='/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
NIGHT='#0b0b0c'
COUNT=6
# The titles of the first five images, the fourth in two versions, the iPad having its own; then what is said of the
# speedrun and of the HARDCORE mode, and the words of the banner.
TEXTS={
 'fr':['Remplissez<br>la barre.', 'Jamais de la<br>même façon.', 'À vous<br>de trouver.', 'Votre téléphone<br>est la manette.', 'Votre iPad<br>est la manette.', 'Créez<br>vos niveaux.', 'Tous les niveaux,<br>contre la montre.', 'Les mêmes, mais une erreur<br>casse la barre.', '100 façons de la remplir.'],
 'en':['Fill<br>the bar.', 'Never the<br>same way.', 'Find out<br>how.', 'Your phone is<br>the controller.', 'Your iPad is<br>the controller.', 'Make your<br>own levels.', 'Every level,<br>against the clock.', 'The same ones, but one<br>mistake breaks the bar.', '100 ways to fill it.'],
 'de':['Füll<br>den Balken.', 'Nie auf die<br>gleiche Art.', 'Finde<br>heraus, wie.', 'Dein Handy ist<br>der Controller.', 'Dein iPad ist<br>der Controller.', 'Bau deine<br>eigenen Level.', 'Alle Level,<br>gegen die Zeit.', 'Dieselben, aber ein Fehler<br>zerbricht den Balken.', '100 Arten, ihn zu füllen.'],
 'es':['Llena<br>la barra.', 'Nunca de la<br>misma forma.', 'Descubre<br>cómo.', 'Tu teléfono<br>es el mando.', 'Tu iPad<br>es el mando.', 'Crea<br>tus niveles.', 'Todos los niveles,<br>contrarreloj.', 'Los mismos, pero un error<br>rompe la barra.', '100 formas de llenarla.'],
 'pt':['Encha<br>a barra.', 'Nunca do<br>mesmo jeito.', 'Descubra<br>como.', 'Seu celular<br>é o controle.', 'Seu iPad<br>é o controle.', 'Crie seus<br>níveis.', 'Todos os níveis,<br>contra o relógio.', 'Os mesmos, mas um erro<br>quebra a barra.', '100 jeitos de enchê-la.'],
 'it':['Riempi<br>la barra.', 'Mai allo<br>stesso modo.', 'Scopri<br>come.', 'Il tuo telefono<br>è il controller.', 'Il tuo iPad<br>è il controller.', 'Crea<br>i tuoi livelli.', 'Tutti i livelli,<br>contro il tempo.', 'Gli stessi, ma un errore<br>spezza la barra.', '100 modi per riempirla.'],
 'nl':['Vul<br>de balk.', 'Nooit op<br>dezelfde manier.', 'Ontdek<br>zelf hoe.', 'Je telefoon is<br>de controller.', 'Je iPad is<br>de controller.', 'Maak je<br>eigen levels.', 'Alle levels,<br>tegen de klok.', 'Dezelfde, maar één fout<br>breekt de balk.', '100 manieren om hem te vullen.'],
 'pl':['Wypełnij<br>pasek.', 'Nigdy w ten<br>sam sposób.', 'Odkryj,<br>jak.', 'Twój telefon<br>to kontroler.', 'Twój iPad<br>to kontroler.', 'Twórz własne<br>poziomy.', 'Wszystkie poziomy,<br>na czas.', 'Te same, ale jeden błąd<br>łamie pasek.', '100 sposobów, by go wypełnić.'],
 'tr':['Çubuğu<br>doldur.', 'Asla aynı<br>şekilde değil.', 'Nasılını<br>sen bul.', 'Kumanda,<br>telefonun.', 'Kumanda,<br>iPad’in.', 'Kendi<br>bölümlerini yap.', 'Bütün bölümler,<br>zamana karşı.', 'Aynı bölümler, ama tek hata<br>çubuğu kırar.', 'Onu doldurmanın 100 yolu.'],
 'ru':['Заполните<br>полоску.', 'Каждый раз<br>по-новому.', 'Как?<br>Решать вам.', 'Ваш телефон —<br>это джойстик.', 'Ваш iPad —<br>это джойстик.', 'Создавайте<br>свои уровни.', 'Все уровни<br>на время.', 'Те же, но одна ошибка<br>ломает полоску.', '100 способов её заполнить.'],
 'id':['Penuhi<br>bilahnya.', 'Caranya<br>selalu beda.', 'Temukan<br>caranya.', 'Ponselmu adalah<br>pengendalinya.', 'iPad-mu adalah<br>pengendalinya.', 'Buat levelmu<br>sendiri.', 'Semua level,<br>melawan waktu.', 'Level yang sama, tapi satu<br>kesalahan mematahkan bilah.', '100 cara mengisinya.'],
 'ja':['バーを<br>満たそう。', '方法は<br>毎回ちがう。', '見つけるのは<br>あなた。', 'スマホが<br>コントローラー。', 'iPadが<br>コントローラー。', '自分のレベルを<br>作ろう。', '全レベルを、<br>タイムアタック。', '同じレベル。でも一度の<br>ミスでバーが折れる。', '満たす方法は100通り。'],
 'ko':['바를<br>채우세요.', '방법은<br>매번 달라요.', '방법은 직접<br>찾아보세요.', '휴대폰이<br>컨트롤러예요.', 'iPad가<br>컨트롤러예요.', '나만의 레벨을<br>만드세요.', '모든 레벨을<br>시간과 겨루며.', '같은 레벨, 하지만 실수<br>한 번이면 바가 부러져요.', '채우는 방법은 100가지.'],
 'zh':['填满<br>进度条。', '每次方法<br>都不同。', '怎么填，<br>你来找。', '你的手机<br>就是手柄。', '你的 iPad<br>就是手柄。', '制作你自己的<br>关卡。', '所有关卡，<br>争分夺秒。', '同样的关卡，但一次失误<br>进度条就断。', '100 种填满它的方法。'],
}
PLACES={'fr':('fr-FR','fr-FR'),'en':('en-US','en-US'),'de':('de-DE','de-DE'),'es':('es-ES','es-ES'),'pt':('pt-BR','pt-BR'),'it':('it-IT','it'),'nl':('nl-NL','nl-NL'),
 'pl':('pl-PL','pl'),'tr':('tr-TR','tr'),'ru':('ru-RU','ru'),'id':('id','id'),'ja':('ja-JP','ja'),'ko':('ko-KR','ko'),'zh':('zh-CN','zh-Hans')}

class Kind:
    """A device and the images its store wants, laid out on a stage `high` high, and as wide as the image asks."""
    def __init__(self,name,size,high,ratio,title,device,low,pair,pairlow):
        # title: its size; device, low: how wide the device is, and how far down its middle; pair, pairlow: for the last image
        self.name,self.size,self.high,self.ratio,self.title,self.device,self.low,self.pair,self.pairlow=name,size,high,ratio,title,device,low,pair,pairlow
        self.scale=size[1]/high; self.wide=size[0]/self.scale
    def screen(self,shot,x,y,w,turn=0,plain=True,clock=False):
        """A device and its screen. The levels go without their way back, for there is nowhere to go; the clock of a run
        is written larger than in the game, where it would not be read at this size."""
        edge=w*.0135; h=(w-2*edge)*self.ratio+2*edge
        over='<b style="left:0;top:4%;width:6.5%;height:11%"></b>' if plain else ''
        if clock: over+=f'<em style="left:7%;top:5%;font-size:{w*.042:.1f}px">0:03.5</em>'
        return f'<div class=device style="left:{x-w/2:.1f}px;top:{y-h/2:.1f}px;width:{w}px;height:{h:.1f}px;border-width:{edge:.1f}px;border-radius:{w*.062:.1f}px;transform:rotate({turn}deg)"><img src="{self.name}/{shot}.png">{over}</div>'

def bar(colour,full,text,size,wide,top=20,side=92,lang=''):
    """The ground, filled up to there, and the words, which change colour at the same place."""
    if any('\u3000'<c<'\uffff' for c in text): size*=.88
    at=lambda a,b:f'linear-gradient(90deg,{a} {full}%,{b} {full}%)'
    return f'<div class=ground style="background:{at(colour,NIGHT)}"></div><div class=ink {lang} data-wide={wide-2*side:.0f} style="top:{top}px;padding:{size*.24:.0f}px {side}px {size*.2:.0f}px;font-size:{size}px;background-image:{at(NIGHT,"#fff")}"><span>{text}</span></div>'

def images(k,l):
    fill,never,find,phone,ipad,make,run,hard,_=TEXTS[l]; W,w,y=k.wide,k.device,k.low; x=W-w/2-125
    half=lambda left,title,text,c,ink,size=146:f'<div class=mode lang=en data-wide={W/2-150:.0f} style="left:{left}px;top:84px;font-size:{size}px;color:{c}"><span>{title}</span></div><div class=mode data-wide={W/2-150:.0f} style="left:{left+7}px;top:262px;font-size:52px;letter-spacing:-.04em;line-height:1.12;color:{ink}"><span>{text}</span></div>'
    crack='0 0,50.6% 0,49.2% 17%,51.3% 31%,48.6% 49%,51% 63%,49% 82%,50.4% 100%,0 100%'
    return [
     bar('#FF6B5E',20,fill,k.title,W)+k.screen('1',x,y,w,-3),
     bar('#7AE582',36,never,k.title,W)+k.screen('57',x,y,w,3),
     bar('#FF9F45',52,find,k.title,W)+k.screen('97',x,y,w,-3),
     bar('#C49BFF',68,ipad if k.name=='ipad' else phone,k.title,W)+k.screen('4',x-20,y+22,w*.96,9),
     bar('#4CC9F0',84,make,k.title,W)+k.screen('workshop-'+l,x,y-20,w,-3,plain=False),
     f'<div class=ground style="background:{NIGHT}"></div><div class=ground style="background:#FFD23F;clip-path:polygon({crack})"></div>'
      +half(84,'Speedrun',run,NIGHT,NIGHT)+half(W/2+80,'HARDCORE',hard,'#FF5A36','#fff')
      +k.screen('1',W/4-2,k.pairlow,k.pair,-4,clock=True)+k.screen('hard-1',W*3/4+6,k.pairlow,k.pair,4),
    ]

def banner(k,l):
    return bar('#FFD23F',58,'Progressbar',158,1024,-6,44,'lang=en')+bar('transparent',58,TEXTS[l][8],38,1024,203,50).replace(NIGHT+' 58%)"></div><div','transparent 58%)"></div><div')+k.screen('1',690,420,600,-3)

CSS='''@font-face{font-family:I;src:url(inter.woff2)}@font-face{font-family:I;src:url(inter-latin-ext.woff2);unicode-range:U+100-24F}@font-face{font-family:I;src:url(inter-cyrillic.woff2);unicode-range:U+400-45F}
*{box-sizing:border-box;margin:0}body{overflow:hidden;font-family:I;font-weight:800;background:#0b0b0c}
.stage{position:absolute;left:0;top:0;transform-origin:0 0;overflow:hidden}.ground{position:absolute;inset:0}
.ink{position:absolute;left:0;width:100%;line-height:.96;letter-spacing:-.055em;white-space:nowrap;color:transparent;-webkit-background-clip:text;background-clip:text}
.mode{position:absolute;line-height:1;letter-spacing:-.055em;white-space:nowrap}.ink span,.mode span{display:inline-block}
:is(.ink,.mode):is(:lang(ja),:lang(ko),:lang(zh)){letter-spacing:-.02em;line-height:1.1}
.device{position:absolute;border:0 solid #17171a;box-shadow:0 0 0 3px #3a3a40;overflow:hidden;background:#000}.device img{width:100%;height:100%;display:block;object-fit:cover}
.device b,.device em{position:absolute;background:#000}.device em{font-style:normal;letter-spacing:-.02em;line-height:1;color:#fff;background:none}'''
# Words too long for the image are written smaller
FIT='<script>document.fonts.ready.then(()=>document.querySelectorAll("[data-wide]").forEach(e=>{const most=e.dataset.wide,wide=e.querySelector("span").offsetWidth;if(wide>most)e.style.fontSize=parseFloat(getComputedStyle(e).fontSize)*most/wide+"px"}))</script>'
def render(work,out,lang,html,w,h):
    page=tempfile.mkdtemp(dir=work)
    with open(page+'/page.html','w') as file: file.write(f'<!doctype html><html lang={lang}><meta charset=utf-8><base href="file://{HERE}/"><style>{CSS}</style>{html}{FIT}')
    os.makedirs(os.path.dirname(out),exist_ok=True)
    # Chrome sometimes leaves the foot of the page out: the left edge is of one colour on all of them
    for _ in range(5):
        subprocess.run([C,'--headless=new','--disable-gpu','--hide-scrollbars','--allow-file-access-from-files',f'--user-data-dir={page}/profile',f'--window-size={w},{h}','--virtual-time-budget=2000',f'--screenshot={out}',f'file://{page}/page.html'],capture_output=True,timeout=50,check=True)
        with Image.open(out) as image: whole=image.size==(w,h) and image.getpixel((4,4))==image.getpixel((4,h-4))
        if whole: return
    sys.exit(f'{out} is not whole')

KINDS=[
 Kind('android',(1920,1080),1080,.45,188,1130,785,800,740),
 # The sizes Apple wants: iPhone 6.9 inches, iPad 13 inches
 Kind('iphone',(2868,1320),1080,1320/2868,204,1230,800,960,760),
 Kind('ipad',(2752,2064),1440,.75,204,1180,955,830,930),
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
    for l in spoken or TEXTS:
        for i,drawing in enumerate(images(k,l),1):
            jobs.append((f'{STORE}/{name(k.name,l,i)}',l,f'<div class=stage style="width:{k.wide:.1f}px;height:{k.high}px;transform:scale({k.scale})">{drawing}</div>',*k.size))
        if k.name=='android': jobs.append((f'{STORE}/{name(k.name,l,0)}',l,f'<div class=stage style="width:1024px;height:500px">{banner(k,l)}</div>',1024,500))
with tempfile.TemporaryDirectory(ignore_cleanup_errors=True) as work, ThreadPoolExecutor(4) as pool:
    list(pool.map(lambda job:render(work,*job),jobs))
