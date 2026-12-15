"""Generate original vector typography for the theatre. Run with Python + fontTools.
No archives, copied posters, images or artwork enter the generated print atlas.
"""
from pathlib import Path
import math
import random

from fontTools.ttLib import TTFont
from fontTools.varLib.instancer import instantiateVariableFont
from fontTools.pens.svgPathPen import SVGPathPen

root=Path(__file__).resolve().parents[2]
fonts=root / 'memory/fonts'
def typeface(name,weight):
    f=TTFont(fonts/(name+'.ttf'))
    if 'fvar' in f:
        f=instantiateVariableFont(f,{'wght':weight})
    return f,f.getGlyphSet()
roman=typeface('CormorantGaramond',570)
display=typeface('CormorantGaramond',700)
sans=typeface('GolosText',560)
definitions={}
s=[]
random.seed(1941)

def text(label,x,y,w,font=roman,c='#352721',align='center',space=0,slant=0):
    f,g=font
    cmap=f.getBestCmap()
    cursor=0
    line=[]
    for ch in label:
        name=cmap.get(ord(ch),'space')
        key=(id(f),name)
        if key not in definitions:
            pen=SVGPathPen(g)
            g[name].draw(pen)
            definitions[key]=[len(definitions),pen.getCommands()]
        i=definitions[key][0]
        if ch!=' ':
            line.append(f'<use xlink:href="#g{i}" x="{cursor}"/>')
        cursor+=f['hmtx'][name][0]+space
    scale=w/(cursor-space)
    left=x if align=='left' else (x-w if align=='right' else x-w/2)
    s.append(f'<g fill="{c}" transform="translate({left:.2f} {y:.2f}) scale({scale:.6f} {-scale:.6f}) skewX({slant})">')
    s.extend(line)
    s.append('</g>')

def path(d,c,stroke=False,weight=1):
    attrs=f'fill="none" stroke="{c}" stroke-width="{weight}"' if stroke else f'fill="{c}"'
    s.append(f'<path d="{d}" {attrs}/>')
def rect(x,y,w,h,c):
    path(f'M{x} {y}h{w}v{h}h{-w}Z',c)
def rule(y,c,x=35,w=442,h=2):
    rect(x,y,w,h,c)
def begin(idx,c):
    if s: s.append('</g>')
    s.append(f'<g transform="translate({512*(idx%3)} {896*(idx//3)})">')
    rect(0,0,512,896,c)
cream='#f3e7d2'
gold='#d9b677'
blue='#233748'
ink='#382b28'
red='#8e3128'

def cinema_border(c):
    for margin,line in [(16,2.4),(22,.9)]:
        path(f'M{margin} {margin}H{512-margin}V{896-margin}H{margin}Z',c,True,line)
    for x in (24,488):
        for y in (24,872):
            a=1 if x==24 else -1
            b=1 if y==24 else -1
            s.append(f'<g transform="translate({x} {y}) scale({a} {b})">')
            path('M0 0 H61 Q35 5 31 16 Q21 18 18 25 L8 17 L3 65Z',c)
            path('M31 19 Q96 25 86 0 M22 23 Q25 61 47 37 T20 40',c,True,2)
            s.append('</g>')

# Cut-paper profile, comb, brass earring and peony. Ink plates share one register.
begin(0,'#74242b')
dark='#27141e'
s.append('<circle cx="258" cy="456" r="199" fill="#c34431"/>')
for j in range(84):
    a=j*360/84
    path_start='M248 251L256 341L261 251Z'
    s.append(f'<path fill="#dc6a42" transform="rotate({a} 258 456)" d="{path_start}"/>')
path('M166 662Q249 644 240 536C180 518 144 475 148 407S236 284 300 311Q378 324 365 398Q359 416 386 448L365 455L367 470L355 474L362 480C344 492 363 518 326 508L300 503Q281 582 415 665Q286 640 166 662Z',cream)
path('M102 658Q190 586 179 521C59 522 25 384 154 364C165 295 288 255 341 323Q280 324 253 377Q215 452 301 498Q281 538 292 557L369 616L428 673Q283 649 102 658Z',dark)
path('M255 344Q310 409 352 364Q338 383 325 374Q288 364 313 411Q248 402 255 344Z',dark)
path('M295 417Q329 405 352 411L341 418L333 414L325 421Z',dark)
path('M357 464L367 469L353 477L338 467Z','#ac2b2c')
path('M157 513Q74 562 89 602C74 541 189 524 213 462C205 556 142 530 125 579Q121 608 146 590Q131 625 111 596C103 574 121 552 157 513Z',dark)
for i in range(7):
    path(f'M{100+12*i} 654L{203+7*i} 563L{159+27*i} 649Z','#bc3530')
for i in range(3):
    s.append(f'<ellipse cx="249" cy="482" rx="{26-i*8}" ry="{45-i*9}" stroke="{gold}" fill="none" stroke-width="3"/>')
for i in range(37):
    angle=i*2.39996
    d=(1-i/39)**.7
    a=41*d
    b=27*d
    x=166+58*d*math.cos(angle)
    y=366+49*d*math.sin(angle)
    s.append(f'<g transform="translate({x:.1f} {y:.1f}) rotate({math.degrees(angle)+90:.1f})">')
    path(f'M{-a:.1f} 0 q{a:.1f} {-2*b:.1f} {2*a:.1f} 0 q{-a:.1f} {-b*.66:.1f} {-2*a:.1f} 0Z',['#8b2931','#da4434','#ed7345'][i%3])
    s.append('</g>')
cinema_border(gold)
text('ЖОРЖ БИЗЕ',256,79,148,sans,gold,space=100)
text('Кармен',256,215,463,display,cream,slant=8)
text('Опера в четырёх действиях',256,716,358,roman,cream)
rule(757,gold,150,212,1)
text('ДОНБАСС ОПЕРА',256,808,267,sans,gold,space=160)
text('Большая сцена',256,844,126,roman,cream)

# The winter ballet, a silhouette of a spruce forest over a lake at dusk.
begin(1,'#284251')
for j in range(25):
    c='#%02x%02x%02x'%(30+j*3,53+j*3,71+j*3)
    rect(0,300+j*19,512,20,c)
for i in range(88):
    x=random.randint(20,490);y=random.randint(200,510);r=random.choice([1,1,1,2,4])
    path(f'M{x-r} {y}l{r} {-2*r}l{r} {2*r}l{-r} {2*r}Z',cream)
s.append(f'<circle cx="314" cy="454" r="52" fill="{cream}"/>')
for row in range(3):
    for i in range(16):
        x=24+i*30+random.randrange(-7,8)
        y=647+row*44
        h=72+int(random.random()*172*(.4+abs(x-256)/215))
        c=['#45687a','#335164','#1c3244'][row]
        for j in range(7):
            r=6+j*3
            path(f'M{x} {y-h+j*h//9} l{-r} {h//3} l{r} -9 l{r} 9 Z',c)
rect(0,710,512,186,'#1c3244')
# Ballet silhouette in arabesque, printed over the winter backdrop.
ice='#f5ecd4'
s.append('<g transform="translate(-8 3) rotate(-8 252 462)">')
path('M251 423Q258 415 268 407L266 398C245 366 278 363 290 383L296 391L290 393L288 404L276 403Q265 419 286 426Q304 438 277 456Q259 476 258 494L223 477L249 449Q238 434 251 423Z',ice)
path('M245 428Q173 447 124 389L109 370L121 377Q169 417 209 410L263 417Z',ice)
path('M274 420Q310 384 308 355Q306 316 283 304L262 301L284 293Q368 342 289 439Z',ice)
path('M232 462Q164 484 111 534Q194 551 324 565Q294 490 256 470Z',ice)
path('M226 498L247 504L242 590L227 674L225 699Q213 692 217 660L217 587Z',ice)
path('M211 506L142 488L101 469L43 454Q60 449 72 451L154 465L233 489Z',ice)
for j in range(9):path(f'M242 482L{132+j*21} {533+j*3}',gold,True,1.2)
s.append('</g>')
cinema_border(gold)
text('П. И. ЧАЙКОВСКИЙ' ,256,96,238,sans,gold,space=91)
text('ЩЕЛКУНЧИК',256,190,466,display,cream,space=-22)
text('Балет в двух действиях',256,249,283,roman,cream,slant=10)
text('ЗИМНИЙ СЕЗОН',256,804,285,roman,cream,space=65)
text('ДОНБАСС ОПЕРА',256,853,164,sans,gold,space=80)

# A two-colour letterpress broadside with a music engraving.
begin(2,'#deccab')
cinema_border(red)
rule(42,ink)
rule(50,ink,35,442,1)
text('ДОНЕЦКИЙ ТЕАТР',256,101,292,display,ink,space=56)
text('ОПЕРЫ И БАЛЕТА',256,139,241,roman,ink,space=94)
text('М. И. ГЛИНКА',256,248,203,sans,ink,space=112)
text('ИВАН',256,372,305,display,red)
text('СУСАНИН',256,472,441,display,red,space=-24)
text('Опера в четырёх действиях с эпилогом',256,538,410,roman,ink,slant=8)
for i in range(5): rule(621+i*8,ink,64,384,1)
for j in range(22):
    x=78+j*17
    y=621+random.randrange(9)*4
    s.append(f'<ellipse cx="{x}" cy="{y}" rx="5" ry="3" fill="{ink}"/>')
    rect(x+4,y-27,1,27,ink)
text('Открытие сезона',256,751,293,roman,red,slant=12)
text('О Р К Е С Т Р   И   Х О Р   Т Е А Т Р А',256,811,307,sans,ink)
rule(846,ink)

# The box-office programme is dense and uses a different, sober grid.
begin(3,'#e1d5bc')
text('Донбасс Опера',32,86,342,display,ink,'left')
text('зимний репертуар',34,126,244,roman,ink,'left',slant=9)
rect(0,164,512,674,'#336266')
for i,(day,title,author,genre) in enumerate([
    ('05','Риголетто','Джузеппе Верди','опера'),('12','Кармен','Жорж Бизе','опера'),
    ('13','Дон Кихот','Людвиг Минкус','балет'),('19','Щелкунчик','П. И. Чайковский','балет'),
    ('20','Летучая мышь','Иоганн Штраус','оперетта'),('25','Концерт','Симфонический оркестр','зимний вечер')]):
    y=198+i*105
    text(day,32,y+51,54,display,cream,'left')
    text('ДЕКАБРЯ',33,y+72,52,sans,gold,'left',space=65)
    text(author,126,y+7,7*len(author),sans,cream,'left')
    text(title,125,y+53,min(330,25*len(title)),display,cream,'left')
    text(genre,128,y+73,8*len(genre),roman,gold,'left',slant=10)
    if i<5: rule(y+86,gold,29,455,1)
text('ГЛАВНАЯ СЦЕНА',256,874,212,sans,ink,space=161)

begin(4,'#c7cabb')
text('Пётр Чайковский',256,114,315,roman,ink,slant=8)
path('M0 611Q151 559 279 622Q420 672 512 595V896H0Z','#334d5b')
for j in range(16):
    x=51+j*17
    path(f'M{x} {476+j*7}Q{177+j*14} {411-j*14} {375+j*3} {239+j*14}Q{327+j*6} 478 267 565Z',cream)
path('M64 547Q260 650 412 553Q394 487 366 430Q336 383 366 329Q397 286 440 334L414 333Q351 325 398 406Q493 574 404 602Q177 656 64 547Z',cream)
text('Лебединое',39,687,364,display,cream,'left',slant=9)
text('озеро',468,767,231,display,cream,'right',slant=9)
text('БАЛЕТ',42,853,127,sans,gold,'left',space=168)

begin(5,'#352932')
rect(29,21,3,854,gold)
text('ВЕЧЕР',65,111,228,display,cream,'left')
text('РОМАНСА',63,188,375,display,cream,'left')
text('Камерная сцена',65,243,232,roman,gold,'left',slant=11)
for n in range(21):
    y=330+n*18
    rect(178,y,334,17,'#d7cdb5')
    if n%7 not in (2,6):rect(315,y+11,197,11,'#211d26')
text('Голос',69,757,169,roman,cream,'left',slant=11)
text('и фортепиано',68,812,317,roman,cream,'left',slant=11)
s.append('</g>')
defs=''.join(f'<path id="g{i}" d="{d}"/>' for i,d in definitions.values() if d)
atlas='<svg xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink" width="1536" height="1792" viewBox="0 0 1536 1792">\n<defs>'+defs+'</defs>\n'+'\n'.join(s)+'\n</svg>'
(root/'memory/opera/posters.svg').write_text(atlas,encoding='utf-8')
