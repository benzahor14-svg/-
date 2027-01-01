"""יוצר את מפות הפיקסלים של הכוריאוגרפיות (כל פיקסל = שלט שמחזיק אוהד אחד)."""
from PIL import Image, ImageDraw, ImageFont
import os
F="/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf"
def text(s,w,h,pad=1,border=False):
    S=16
    im=Image.new("L",(w*S,h*S),0); d=ImageDraw.Draw(im)
    f=ImageFont.truetype(F,400); b=d.textbbox((0,0),s,font=f,direction="rtl")
    t=Image.new("L",(b[2]-b[0],b[3]-b[1]),0); ImageDraw.Draw(t).text((-b[0],-b[1]),s,font=f,fill=255,direction="rtl")
    ih=(h-2*pad)*S; iw=min((w-4)*S,int(t.width*ih/t.height*1.15))
    t=t.resize((iw,ih)); im.paste(t,((w*S-iw)//2,pad*S))
    im=im.resize((w,h),Image.BOX); px=im.load()
    return ["".join("1" if px[x,y]>105 else "0" for x in range(w)) for y in range(h)]
def crown(w,h):
    S=8; im=Image.new("L",(w*S,h*S),0); d=ImageDraw.Draw(im)
    c=w*S/2; k=h*S
    d.polygon([(c-k*.62,k*.16),(c-k*.3,k*.5),(c,k*.06),(c+k*.3,k*.5),(c+k*.62,k*.16),(c+k*.5,k*.74),(c-k*.5,k*.74)],fill=255)
    d.rectangle([c-k*.5,k*.8,c+k*.5,k*.94],fill=255)
    im=im.resize((w,h),Image.BOX); px=im.load()
    return ["".join("1" if px[x,y]>120 else "0" for x in range(w)) for y in range(h)]
maps={"maccabi":text("מכבי חיפה",108,18,2),"haifa":text("חיפה",64,18,2),"apes":text("קופים",64,18,2),
      "twelve":text("12",64,18,1),"player":text("השחקן ה-12",108,18,3),"crown":crown(64,18)}
out="-- נוצר אוטומטית על ידי build/make_bitmaps.py\nreturn {\n"
for k,v in maps.items():
    out+="\t%s = {\n"%k+"".join('\t\t"%s",\n'%r for r in v)+"\t},\n"
    print(k); print("\n".join(r.replace("0","·").replace("1","█") for r in v))
open(os.path.join(os.path.dirname(__file__),"../src/shared/Bitmaps.luau"),"w").write(out+"}\n")
