"""Checks the texts and the images of both store listings against the limits of the stores: python3 store/source/check.py
fiche.txt holds the title, the short description and the long one, separated by lines of three dashes."""
import os,re,struct,sys
STORE=os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PLAY='fr-FR en-US de-DE es-ES pt-BR it-IT nl-NL pl-PL tr-TR ru-RU id ja-JP ko-KR zh-CN'.split()
APPLE='en-US fr-FR es-ES pt-BR de-DE it nl-NL pl tr ru id ja ko zh-Hans'.split()
APPLE_FILES={'name.txt':30,'subtitle.txt':30,'promo.txt':170,'keywords.txt':100,'description.txt':4000,'whatsnew.txt':4000}
faults=[]
def fault(where,what): faults.append(f'{where}: {what}')
def read(path):
    try:
        with open(f'{STORE}/{path}',encoding='utf-8') as file: return file.read().rstrip('\n')
    except FileNotFoundError: fault(path,'missing'); return ''
def limit(where,text,most,size=len):
    if not text.strip(): fault(where,'empty')
    if size(text)>most: fault(where,f'{size(text)} for {most} at most')
    if text!=text.strip(): fault(where,'spaces around')
    return f'{size(text)}/{most}'
def octets(text): return len(text.encode())
def image(path,sizes):
    """Neither store wants transparency."""
    with open(f'{STORE}/{path}','rb') as file: head=file.read(26)
    size=struct.unpack('>II',head[16:24])
    if head[:4]!=b'\x89PNG' or size not in sizes: fault(path,f'size {size}')
    if head[25]!=2: fault(path,'must be a PNG without transparency')

for l in PLAY:
    parts=read(f'{l}/fiche.txt').split('\n---\n')
    if len(parts)!=3: fault(f'{l}/fiche.txt','three parts wanted'); continue
    got=[limit(f'{l} {what}',part,most) for what,part,most in zip(('title','short','long'),parts,(30,80,4000))]
    news=read(f'{l}/nouveautes.txt')
    got.append(limit(f'{l} news',news,500))
    if '60' in ''.join(parts) or '100' not in parts[1] or '100' not in parts[2]: fault(l,'100 levels, not 60')
    if '100' not in news or '40' not in news: fault(l,'news without the 100 levels, 40 of them new')
    print('Play ',l.ljust(8),*got)

for l in APPLE:
    texts={file:read(f'appstore/{l}/{file}') for file in APPLE_FILES}
    # Apple counts the keywords in bytes: a Cyrillic letter is two, a Chinese character three
    got=[limit(f'{l} {file}',texts[file],most,octets if file=='keywords.txt' else len) for file,most in APPLE_FILES.items()]
    words=texts['keywords.txt'].split(',')
    if len(set(words))<len(words): fault(l,'a keyword twice')
    named=set(re.findall(r'\w+',(texts['name.txt']+' '+texts['subtitle.txt']).lower()))
    for word in words:
        if len(word)<3: fault(l,f'keyword under three characters: {word}')
        if word!=word.strip(): fault(l,f'space around a keyword: {word}')
        if named&set(word.lower().split()) or word.lower() in texts['name.txt'].lower(): fault(l,f'keyword already in the name or subtitle: {word}')
    everything='\n'.join(texts.values())
    # Nothing of the other platform, nor of the former number of levels
    for banned in('android','google','play store','play games','galaxy','pixel','60'):
        if banned in everything.lower(): fault(l,f'says "{banned}"')
    if 'iPhone' not in texts['description.txt'] or 'iPad' not in texts['description.txt']: fault(l,'must say iPhone and iPad')
    for file in('subtitle.txt','promo.txt','description.txt'):
        if '100' not in texts[file]: fault(l,f'{file} without the 100 levels')
    if '100' not in texts['whatsnew.txt'] or '40' not in texts['whatsnew.txt']: fault(l,'news without the 100 levels, 40 of them new')
    print('Apple',l.ljust(8),*got)

notes=read('appstore/review-notes.txt')
print('Apple review notes',limit('review notes',notes,4000,octets))

for l,name,feature in(('fr-FR','capture','presentation'),('en-US','screenshot','feature')):
    image(f'{l}/{feature}.png',[(1024,500)])
    for i in range(1,9):
        image(f'{l}/{name}-{i}.png',[(1920,1080)])
        image(f'appstore/images/{l}/iphone-{i}.png',[(2868,1320)])
        image(f'appstore/images/{l}/ipad-{i}.png',[(2752,2064)])

print(*faults or ['Everything fits.'],sep='\n')
sys.exit(bool(faults))
