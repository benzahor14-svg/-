"""גוזר את הדגלים והתפאורות האמיתיים מהתמונות ב-images/source, מיישר אותם, וממיר למלבנים צבעוניים
ש-Roblox מצייר בלי להעלות תמונה. הגזירות החדות נשמרות ב-images, להעלאה למי שרוצה חדות מלאה."""
from PIL import Image,ImageDraw,ImageFilter,ImageOps
import os,sys
H=os.path.dirname(os.path.abspath(__file__)); SRC=H+"/../images/source/"; OUT=H+"/../images/"
# שם: קובץ, ארבע פינות (שמאל-עליון, ימין-עליון, ימין-תחתון, שמאל-תחתון), רוחב ביחידות, תקרת מלבנים, [מסכה], [רקע]
Q=lambda x0,y0,x1,y1:[(x0,y0),(x1,y0),(x1,y1),(x0,y1)]
P={
 "giant":("3.webp",[(70,182),(560,182),(740,440),(40,440)],190,3000,[(108,188),(330,190),(515,203),(600,300),(712,372),(735,398),(725,425),(690,436),(540,436),(330,418),(230,400),(130,350),(82,318),(84,290),(100,250)],(226,236,230)),
 "uncle":("9.png",Q(0,207,494,419),190,4200),
 "memory":("11.png",[(50,182),(690,182),(734,267),(8,267)],190,2600),
 "crew":("6.png",[(140,228),(397,235),(397,270),(138,272)],560,2600),
 "mercyLow":("5.png",[(0,321),(516,327),(516,354),(0,347)],1400,3000),
 "uncleLow":("9.png",Q(0,422,494,452),1400,1700),
 "memoryLow":("11.png",Q(12,268,732,299),1400,3000),
 "nidlakLow":("7.webp",[(36,280),(738,271),(738,300),(36,307)],1400,2000),
 "nidlakMid":("7.webp",[(0,204),(738,191),(738,211),(0,222)],2000,3000),
 "cowaMid":("10.png",[(0,180),(447,179),(447,211),(0,212)],1400,2600),
 "roar":("2.png",Q(252,92,592,354),130,700,[(258,130),(330,110),(420,98),(505,98),(545,106),(583,168),(560,215),(530,260),(500,335),(450,345),(412,350)],(22,24,34)),
 "club":("4.webp",Q(0,68,146,228),92,600,[(0,92),(35,74),(85,74),(142,92),(108,160),(75,226),(45,215),(0,185)],(20,140,90)),
 "apes":("4.webp",Q(418,68,554,186),115,600,[(418,82),(445,74),(470,76),(495,94),(549,88),(550,120),(525,186),(490,186)],(214,240,226)),
 "israel":("12.png",[(46,148),(507,147),(535,429),(22,430)],165,800),
 "star":("13.png",[(60,102),(126,98),(112,170),(63,177)],95,500),
 "gold":("13.png",Q(68,0,146,98),80,600,[(85,2),(92,2),(118,40),(142,92),(128,97),(100,90),(70,76),(74,40)],(16,112,58)),
 "ape2":("13.png",Q(132,92,216,216),80,600,[(140,100),(212,92),(210,160),(200,212),(180,214),(168,180),(150,150)],(52,56,54)),
 "bite":("13.png",Q(384,82,452,152),100,500,[(394,84),(412,94),(450,136),(436,146),(386,150),(384,140)],(20,130,66)),
 "greek":("13.png",[(55,301),(114,299),(121,340),(61,328)],130,500),
 "gaBanner":("13.png",[(259,291),(398,286),(404,309),(266,319)],480,900),
 "emblem":("7.webp",Q(10,328,96,406),110,700,[(14,352),(30,334),(70,330),(90,350),(92,385),(75,402),(35,402),(16,388)],(12,16,14)),
}
def persp(im,q,w,h):
    # פתרון שמונת המקדמים של המרת הפרספקטיבה
    A=[];B=[]
    for (X,Y),(u,v) in zip([(0,0),(w,0),(w,h),(0,h)],q): A+=[[X,Y,1,0,0,0,-u*X,-u*Y],[0,0,0,X,Y,1,-v*X,-v*Y]];B+=[u,v]
    import numpy as np
    return im.transform((w,h),Image.PERSPECTIVE,np.linalg.solve(A,B),Image.BICUBIC)
WB={"uncle","uncleLow","cowaMid","memory","memoryLow","nidlakLow","nidlakMid","crew","mercyLow","roar","emblem"}
def crop(k,f,q,w,mask=None,bg=None,h=400):
    im=Image.open(SRC+f).convert("RGB")
    o=persp(im,q,int(w*h/100),h)
    o=ImageOps.autocontrast(o,cutoff=(1,1),preserve_tone=k not in WB); o=Image.blend(ImageOps.grayscale(o).convert("RGB"),o,1.25)
    if k=="emblem": # מורידים את הדשא שמאחורי הסמל
        d=o.load()
        for y in range(o.height):
            for x in range(o.width):
                a,b,c=d[x,y]
                if a>95 and b>a*.95 and c<a*.5: d[x,y]=bg
    if mask:
        m=Image.new("L",(im.width*4,im.height*4),0);ImageDraw.Draw(m).polygon([(a*4,b*4) for a,b in mask],fill=255)
        m=persp(m.resize(im.size,Image.BOX),q,o.width,o.height);o=Image.composite(o,Image.new("RGB",o.size,bg),m)
    return o.filter(ImageFilter.UnsharpMask(5,90,2))
def rects(im):
    W,Hh=im.size;px=im.load();used=[[False]*W for _ in range(Hh)];bg=max(im.getcolors())[1];out=[]
    for y in range(Hh):
        for x in range(W):
            c=px[x,y]
            if used[y][x] or c==bg: continue
            best=(0,1,1);mw=W;h=0
            while y+h<Hh and h<90:
                w=0
                while w<mw and x+w<W and px[x+w,y+h]==c and not used[y+h][x+w]: w+=1
                if not w: break
                mw=w;h+=1;best=max(best,(w*h,w,h))
            _,w,h=best
            for j in range(h):
                for i in range(w): used[y+j][x+i]=True
            out.append((x,y,w,h,c))
    return bg,out
AB="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789-_"
enc=lambda v:AB[v//64]+AB[v%64]
prev={};idx=[]
def make(k):
    f,q,w,cap,*m=P[k]
    flag=w<180
    im=crop(k,f,q,w,*m,h=400 if w<600 else 110);im.save(OUT+k+".png")
    # תמונה מלאה: פיקסל = תו אחד מתוך 57 צבעים
    ih=150 if flag else 230 if w==190 else 130 if w<600 else 56; iw=round(w*ih/100)
    full=im.resize((iw,ih),Image.LANCZOS).quantize(57,method=Image.MEDIANCUT,kmeans=4,dither=Image.NONE)
    pal=full.getpalette()[:171];pal+=[0]*(171-len(pal)); pix="".join(chr(35+v) for v in full.tobytes()); assert len(pix)==iw*ih
    # גיבוי: מלבנים צבעוניים
    for h in range(100,30,-4):
        W=round(w*h/100)
        if W>1000: continue
        n=im.resize((W,h),Image.LANCZOS).quantize(8,method=Image.MEDIANCUT,kmeans=4,dither=Image.NONE).filter(ImageFilter.ModeFilter(3))
        bg,rs=rects(n)
        if len(rs)<=(600 if flag else cap): break
    p2=n.getpalette();hx=lambda p:"".join("%02x"%v for v in p)
    data="".join(enc(x)+enc(y)+enc(a)+enc(b)+AB[c] for x,y,a,b,c in rs)
    t='-- נוצר אוטומטית על ידי build/make_photos.py מתוך %s\nreturn {\n\tw = %d, h = %d, palette = "%s",\n\trows = %d, colors = "%s",\n\trects = "%s",\n\tpixels = "%s",\n}\n'%(f,iw,ih,hx(pal),h,hx(p2[:24]),data,pix)
    assert len(t)<195000,(k,len(t)); open(H+"/../src/pictures/"+k+".luau","w").write(t)
    c=p2[bg*3:bg*3+3]
    return k,"\t%s = { w = %d, bg = Color3.fromRGB(%d, %d, %d) },"%(k,w,*c),f"{iw}x{ih} {len(t)} fallback {len(rs)}",full.convert("RGB")
from multiprocessing import Pool
with Pool(4) as pool:
    for k,line,info,im in pool.map(make,P,chunksize=1): idx.append(line);prev[k]=im;print(k,info)
open(H+"/../src/shared/PhotoIndex.luau","w").write("-- נוצר אוטומטית על ידי build/make_photos.py\nreturn {\n"+"\n".join(idx)+"\n}\n")
# מוזאיקות השלטים, מתוך התמונות עצמן. 0 לבן, 1 ירוק, 2 שחור, 3 כתום, 4 ליים
import colorsys
def cards(f,q,w,h):
    im=persp(Image.open(SRC+f).convert("RGB"),q,w*6,h*6);im=ImageOps.autocontrast(im,cutoff=(2,3),preserve_tone=True).filter(ImageFilter.MedianFilter(5)).resize((w,h),Image.BOX);o=[]
    for y in range(h):
        r=""
        for x in range(w):
            a,b,c=(v/255 for v in im.getpixel((x,y)));hh,s,v=colorsys.rgb_to_hsv(a,b,c);hh*=360
            r+="3" if s>.5 and (hh<45 or hh>340) and v>.25 else "0" if s<.33 and v>.45 else "2" if v<.3 else "4" if 60<hh<135 and v>.4 else "1" if s>.3 else "2"
        o.append(r)
    return o
M={"big":cards("8.png",Q(0,216,479,366),64,32),"cowa":cards("10.png",Q(20,213,447,258),64,18),"crew":cards("6.png",[(0,140),(447,150),(447,262),(0,262)],64,32)}
open(H+"/../src/shared/PhotoCards.luau","w").write("-- נוצר אוטומטית על ידי build/make_photos.py\nreturn {\n"+"".join("\t%s = {\n"%k+"".join('\t\t"%s",\n'%r for r in v)+"\t},\n" for k,v in M.items())+"}\n")
if len(sys.argv)>1:
    C=["#f6faf6","#009648","#121a16","#f06e1e","#78d63c"]
    for k,v in M.items():
        i=Image.new("RGB",(64,len(v)));[i.putpixel((x,y),tuple(int(C[int(c)][j:j+2],16) for j in(1,3,5))) for y,r in enumerate(v) for x,c in enumerate(r)];prev["m"+k]=i
    sh=Image.new("RGB",(1800,2000),"#555");x=y=mh=0
    for k,i in prev.items():
        g=300/i.height if i.width/i.height<3 else min(890/i.width,300/i.height);i=i.resize((int(i.width*g),int(i.height*g)),Image.NEAREST)
        if x+i.width>1800:x=0;y+=mh+6;mh=0
        sh.paste(i,(x,y));x+=i.width+6;mh=max(mh,i.height)
    sh.save(sys.argv[1])
