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

# A full-page lithographic flower. Only two lettering sizes and two inks.
begin(0,'#742b30')
path('M0 0H512V324Q290 196 0 300Z','#60262b')
for i in range(34):
    t=i*2.39996
    d=(1-i/37)**.7
    a=98*d
    b=53*d
    cx=255+119*d*math.cos(t)
    cy=456+122*d*math.sin(t)
    s.append(f'<g transform="translate({cx:.1f} {cy:.1f}) rotate({math.degrees(t)+90:.1f})">')
    path(f'M{-a:.1f} 0 q{a:.1f} {-2*b:.1f} {2*a:.1f} 0 q{-a:.1f} {-b*.66:.1f} {-2*a:.1f} 0Z',['#b75240','#c56b4a','#d8895a'][i%3])
    s.append('</g>')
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
text('П. И. ЧАЙКОВСКИЙ',256,96,238,sans,gold,space=91)
text('ЩЕЛКУНЧИК',256,190,466,display,cream,space=-22)
text('Балет в двух действиях',256,249,283,roman,cream,slant=10)
text('ЗИМНИЙ СЕЗОН',256,804,285,roman,cream,space=65)
text('ДОНБАСС ОПЕРА',256,853,164,sans,gold,space=80)

# A two-colour letterpress broadside with a music engraving.
begin(2,'#deccab')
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
