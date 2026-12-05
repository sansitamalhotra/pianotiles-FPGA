from pathlib import Path
from PIL import Image, ImageDraw, ImageFont
import re
ROOT=Path(__file__).resolve().parents[1]
MIF=ROOT/'MIF'; ASSETS=ROOT/'assets'
FONT='/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf'
def font(n): return ImageFont.truetype(FONT,n)
def read_mif(path):
    p=[0]*153600
    for line in path.read_text().splitlines():
        m=re.match(r'(?:\[(\d+)\.\.(\d+)\]|(\d+))\s*:\s*([0-9A-F]+);',line)
        if m:
            a,b,c,d=m.groups(); a=int(a or c); b=int(b or a); p[a:b+1]=[int(d,16)]*(b-a+1)
    return p
def image(p):
    im=Image.new('RGB',(320,240)); im.putdata([((v>>6&7)*255//7,(v>>3&7)*255//7,(v&7)*255//7) for v in p]); return im
def words(im): return [(round(r*7/255)<<6)|(round(g*7/255)<<3)|round(b*7/255) for r,g,b in im.getdata()]
def mif(path,p):
    with path.open('w') as f:
        f.write(f'WIDTH=9;\nDEPTH={len(p)};\nADDRESS_RADIX=UNS;\nDATA_RADIX=HEX;\nCONTENT BEGIN\n')
        a=0
        while a<len(p):
            b=a+1
            while b<len(p) and p[b]==p[a]: b+=1
            address=str(a) if b==a+1 else f'[{a}..{b-1}]'
            f.write(f'{address} : {p[a]:03X};\n'); a=b
        f.write('END;\n')
def center(d,y,t,n,fill='white'):
    d.text((160,y),t,font=font(n),fill=fill,anchor='mt')
p=read_mif(MIF/'backgrounds.mif'); menu=image(p[:76800]); game=image(p[76800:]); d=ImageDraw.Draw(menu)
d.rounded_rectangle((32,116,288,201),radius=10,fill='#412264',outline='#df94ff',width=2)
center(d,120,'CHOOSE YOUR TRACK',9,'#ffdfff')
for y,t in [(133,'A   /   MELLOW   /   EASY'),(160,'S   /   ENERGETIC   /   HARD')]:
    d.rounded_rectangle((47,y,272,y+22),radius=5,fill='#733b9b'); center(d,y+5,t,11)
center(d,187,'ENTER / KEY1 TO PLAY',9,'#ffdfff')
result=image(p[:76800]); d=ImageDraw.Draw(result)
d.rounded_rectangle((23,38,297,202),radius=12,fill='#412264',outline='#df94ff',width=2)
center(d,52,'GAME OVER',28,'#ffc9ff'); center(d,87,'A TILE WAS MISSED',10)
d.text((88,105),'SCORE',font=font(11),fill='white',anchor='mt'); d.text((231,105),'BEST',font=font(11),fill='#ffffb0',anchor='mt'); d.rounded_rectangle((57,117,120,143),radius=4,fill='#241338'); d.rounded_rectangle((200,117,263,143),radius=4,fill='#241338'); center(d,151,'ENTER / KEY1  -  MENU',11); center(d,170,'KEY0  -  RESET ALL',10,'#ffdfff'); center(d,185,'HEX: BEST  /  SCORE',9,'#ffdfff')
complete=result.copy(); d=ImageDraw.Draw(complete); d.rectangle((29,43,291,98),fill='#412264'); center(d,52,'SONG COMPLETE',23,'#ffc9ff'); center(d,87,'ALL NOTES PLAYED',10)
for name,im in [('final_menu',menu),('final_game_over',result),('final_complete',complete),('final_gameplay',game)]: im.resize((640,480),Image.Resampling.NEAREST).save(ASSETS/(name+'.png'))
m=mif(MIF/'menu_320.mif',words(menu)); mif(MIF/'game_over.mif',words(result)); mif(MIF/'song_complete.mif',words(complete)); mif(MIF/'final_backgrounds.mif',words(menu)+p[76800:]+words(result)+words(complete.crop((0,40,320,100))))
