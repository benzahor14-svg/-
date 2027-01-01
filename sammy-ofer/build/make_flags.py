"""מצייר את איורי הדגלים המקוריים (וקטור) ומפרק אותם למלבנים ש-Roblox מצייר בלי תמונות חיצוניות."""
from PIL import Image,ImageDraw
import math,os
G,D,LT,W,K,P,DP,GR=(0,138,70),(0,72,40),(70,200,118),(246,250,246),(14,20,17),(150,84,170),(98,46,118),(196,206,200)
def smooth(pts,n=10):
    o=[];m=len(pts)
    for i in range(m):
        a,b,c,d=(pts[(i+k)%m] for k in(-1,0,1,2))
        for j in range(n):
            t=j/n;o.append(tuple(.5*(2*b[q]+(c[q]-a[q])*t+(2*a[q]-5*b[q]+4*c[q]-d[q])*t*t+(3*b[q]-a[q]-3*c[q]+d[q])*t**3) for q in(0,1)))
    return o
def leaf(x,y,a,l,w): 
    c,s=math.cos(a),math.sin(a);return smooth([(x,y),(x+c*l/2-s*w,y+s*l/2+c*w),(x+c*l,y+s*l),(x+c*l/2+s*w,y+s*l/2-c*w)])
# קוף שואג בפרופיל, פונה שמאלה
def roar(x,y,s):
    T=lambda p:[(x+a*s,y+b*s) for a,b in p]
    L=[]
    def add(c,p,sm=True): L.append((c,smooth(T(p)) if sm else T(p)))
    add(D,[(20,12),(32,3),(48,-1),(64,0),(80,10),(91,28),(95,50),(93,72),(99,98),(56,98),(48,86),(56,60),(40,26),(24,22)])  # פרווה ורכס הגולגולת
    for a,b,c,d in((84,12,95,10),(91,26,101,27),(95,44,104,48),(95,62,103,68),(70,2,80,-1)): L.append((D,T([(a-6,b-5),(c,d),(a-3,b+8)])))
    add(G,[(17,19),(26,13),(40,12),(50,18),(55,30),(56,44),(62,56),(60,76),(50,90),(36,96),(22,94),(12,86),(15,79),(30,79),(44,74),(50,62),(46,50),(32,44),(12,44),(6,40),(8,32),(18,27)])
    add(LT,[(20,27),(30,29),(37,35),(36,43),(26,44),(12,43),(6,40),(7,33),(13,29)])                                 # לוע קצר
    add(D,[(14,20),(22,14),(36,14),(48,20),(53,29),(44,29),(34,26),(20,26)])                                           # גבה בולטת
    add(W,[(26,26),(35,27),(39,31),(32,32),(26,30)]);add(K,[(27,26.5),(32,27),(32,31.5),(28,31)])
    add(D,[(9,31),(17,30),(21,34),(16,37),(8,36)]);add(K,[(10,33),(14,32),(15,35),(10,36)])                            # אף רחב
    add(D,[(24,35),(32,38),(31,40),(24,37)]);add(D,[(38,34),(43,40),(41,42),(37,36)])
    add(K,[(12,44),(30,46),(44,50),(51,62),(46,74),(34,81),(17,80),(21,70),(17,57)])
    add(DP,[(28,54),(40,54),(47,63),(43,73),(32,77),(24,74),(27,64)])
    add(P,[(22,67),(30,59),(40,59),(45,66),(39,73),(28,76),(20,74)]);add(DP,[(26,69),(34,65),(40,66),(33,68)])
    for q in([(11,43),(20,44.5),(17,60)],[(21,45),(27,45.5),(24,52)],[(28,45.5),(34,47),(31,54)],[(35,47),(41,49.5),(37,56)],[(14,81),(22,81.5),(20,64)],[(23,82),(29,82),(26,74)],[(30,82),(36,80.5),(33,73)],[(37,80),(42,77),(38,71)]): add(W,q,False)
    add(LT,[(11,83),(24,82),(38,81),(47,74),(51,80),(44,90),(32,94),(18,91)])
    add(LT,[(64,36),(71,33),(77,40),(74,50),(66,51)]);add(G,[(68,39),(72,39),(73,45),(68,47)])
    for a in range(4): add(G,[(66+a*6,60+a*7),(69+a*6,61+a*7),(71+a*5,74+a*6),(68+a*5,73+a*6)])
    return L
def wreath(cx,cy,r,col,l=9,w=2.5):
    o=[]
    for sd in(-1,1):
        for i in range(8):
            a=math.radians(90-sd*(14+i*19));x,y=cx+math.cos(a)*r,cy+math.sin(a)*r;t=a-sd*math.pi/2
            o+= [(col,leaf(x,y,t-.55,l,w)),(col,leaf(x,y,t+.55,l,w))]
    return o
def ell(cx,cy,rx,ry): return [(cx+math.cos(i/48*2*math.pi)*rx,cy+math.sin(i/48*2*math.pi)*ry) for i in range(48)]
def city():
    L=[(LT,ell(100,38,19,19)),(G,smooth([(-20,78),(10,52),(40,36),(66,46),(92,40),(120,54),(165,70),(165,125),(-20,125)]))]
    L+=[(D,[(56,44),(60,18),(66,18),(70,44)]),(D,ell(63,19,8,5)),(D,[(62,4),(64,4),(64,16),(62,16)])]
    for i in range(9): x=10+i*14; h=[10,16,8,13,19,9,15,11,17][i]; L.append((W,[(x,70-h+abs(i-4)),(x+8,70-h+abs(i-4)),(x+8,76),(x,76)]))
    L.append((D,smooth([(-20,76),(10,72),(40,78),(70,73),(100,79),(130,73),(165,78),(165,125),(-20,125)])))
    return L
ART={"roar":(140,roar(0,2,.98)),"giant":(190,[(G,ell(95,50,47,46)),(K,ell(95,50,44,43))]+roar(54,12,.76)),"fence":(600,roar(8,6,.9)+roar(500,6,.9)),
     "club":(140,wreath(70,37,26,W)),"apes":(140,roar(42,8,.57)),"heart":(140,city()),
     "badge":(140,wreath(70,50,35,G)+roar(43,24,.52)),"dropA":(40,roar(4,4,.34)),"scarf":(700,[])}
def rects(poly,w,step):
    Z=8;im=Image.new("1",(w*Z,100*Z));ImageDraw.Draw(im).polygon([(a*Z,b*Z) for a,b in poly],fill=1);px=im.load();act={};out=[]
    ys=[i*step for i in range(int(100/step))]
    for y in ys:
        r=min(100*Z-1,int((y+step/2)*Z));runs=[];st=None
        lo=max(0,int(min(a for a,_ in poly)*Z)-1);hi=min(w*Z,int(max(a for a,_ in poly)*Z)+2)
        for x in range(lo,hi+1):
            on=x<w*Z and px[x,r]
            if on and st is None: st=x
            if not on and st is not None: runs.append((st/Z,x/Z));st=None
        new={}
        for a,b in runs:
            if b-a<.4: continue
            hit=next((k for k in act if abs(k[0]-a)<.45 and abs(k[1]-b)<.45),None)
            if hit: q=act.pop(hit);q[3]=y+step-q[1];new[hit]=q
            else: q=[a,y,b-a,step];out.append(q);new[(a,b)]=q
        act=new
    return out
cols=[];lines=[];S=6;prev=[]
for k,(w,layers) in ART.items():
    im=Image.new("RGB",(w*S,100*S),{"roar":K,"giant":W,"fence":K,"club":G,"apes":W,"heart":(150,214,178),"badge":W,"dropA":G,"scarf":G}[k]);d=ImageDraw.Draw(im);rs=[]
    for c,p in layers:
        if c not in cols: cols.append(c)
        for a,y,b,h in rects(p,w,1 if k!="dropA" else .7): rs.append("%g,%g,%g,%g,%d"%(round(a,2),round(y,2),round(b,2),round(h+.08,2),cols.index(c)+1));d.rectangle([a*S,y*S,(a+b)*S-1,(y+h)*S-1],fill=c)
    print(k,len(rs));lines.append('\t%s = "%s",'%(k,";".join(rs)));prev.append(im)
open(os.path.join(os.path.dirname(os.path.abspath(__file__)),"../src/shared/FlagArt.luau"),"w").write("-- נוצר אוטומטית על ידי build/make_flags.py. כל מלבן: x,y,רוחב,גובה,צבע\nreturn {\n\tcolors = { "+", ".join("{ %d, %d, %d }"%c for c in cols)+" },\n"+"\n".join(lines)+"\n}\n")
import sys
if len(sys.argv)>1:
    sh=Image.new("RGB",(1700,1250),"#555");x=y=0
    for im in [q.resize((q.width*2//3,q.height*2//3)) for q in prev if q.width<2000]:
        if x+im.width>1700:x=0;y+=406
        sh.paste(im,(x,y));x+=im.width+6
    sh.save(sys.argv[1])
