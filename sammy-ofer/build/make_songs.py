"""מקליט את השירים המקוריים: כל הברה מסונתזת בעברית, מושרת בגובה הצליל שלה ומוכפלת למקהלה.
דורש espeak-ng, numpy, scipy, pyworld, soundfile."""
import subprocess,io,os,sys,numpy as np,soundfile as sf,pyworld as pw
from scipy.signal import fftconvolve,butter,sosfilt,resample
from concurrent.futures import ProcessPoolExecutor
SR=24000; HERE=os.path.dirname(os.path.abspath(__file__))
def L(s): return [(a,float(b),int(c)) for a,b,c in (t.split(':') for t in s.split())]
SONGS={
"green":(116,"B.t.B.tt","..x...x.",[
 "ho:1:57 ho:1:60 ho:2:64 ja:.5:62 Rok:.5:62 ?o:1:60 le:2:57","me:.5:57 ha:.5:57 kaR:1:60 mel:1:60 ve:.5:62 ?ad:.5:62 ha:1:64 jam:3:62",
 "Xej:1:64 fa:1:64 Se:.5:62 li:1.5:60 ?at:1:62 ba:1:60 lev:2:57","?i:1:55 taX:1:57 le:1:60 ?o:1:59 lam:4:57"]),
"apes":(132,"B.BtB.tt","x...x...",[
 "ko:1:57 fim:1:57 je:.5:57 Ru:.5:60 kim:1:62 kof:.5:62 tsim:.5:62 ba:.5:60 ja:.5:60 tsi:1:62 ?a:1:57","mi:1:57 Se:.5:57 lo:.5:57 ko:1:60 fets:1:62 lo:1:64 ma:.5:62 gi:1:60 ?a:1.5:57",
 "tnu:1:64 ba:1:64 tof:2:62 ta:.5:60 Ri:1:62 mu:.5:60 kol:2:59","ja:.5:57 Rok:1:60 la:.5:60 van:1.5:62 me:.5:62 ?al:1:60 ha:1:59 kol:2:57"]),
"call":(100,"B...B...B.B.B...","........x.x.x...",["ma:.5:57 ka:.5:57 bi:3:60 Xej:1:64 fa:3:62","ma:.5:57 ka:.5:57 bi:3:60 Xej:1:62 fa:3:57"]),
"carmel":(84,"B.....t.","........",[
 "?oR:1:60 ?al:.5:60 ha:.5:60 kaR:1:62 mel:1:64 ha:.5:64 jam:1:62 SaR:.5:60 la:1:62 nu:1:59","tiS:.5:57 ?im:1:59 da:.5:59 kot:1:60 ha:.5:60 lev:1.5:62 Se:1:60 la:1:59 nu:1:57",
 "gam:1:60 ba:.5:60 ge:1:64 Sem:1.5:64 gam:1:65 ba:.5:64 Ru:1:62 aX:1.5:60","ja:.5:57 Rok:.5:57 la:.5:60 van:1.5:62 ze:1:60 kol:1:59 ha:.5:59 ko:1:57 aX:1.5:57"]),
"yalla":(120,"B.B.ttt.B.B.ttt.","....xxx.....xxx.",["ja:.5:60 la:1.5:64 je:.5:62 Ru:.5:62 kim:2:60 ja:.5:60 la:2.5:57","?od:.5:57 gol:1:60 ?e:.5:60 Xad:1.5:62 ve:.5:62 ?od:1:64 ?e:.5:62 Xad:2.5:57"]),
"nidlak":(126,"B.BtB.tt","..x...x.",["Ro:.5:57 ?e:1:60 ja:.5:60 Rok:2:64 ?a:.5:62 ni:.5:60 nid:1:62 lak:2:57","ha:.5:57 lev:1:60 do:.5:60 fek:2:62 Xa:.5:60 zak:1:62 Xa:.5:62 zak:2:64",
 "Ro:.5:57 ?e:1:60 ja:.5:60 Rok:2:65 ?a:.5:64 ni:.5:62 nid:1:64 lak:2:60","ma:.5:60 ka:.5:60 bi:1:62 Xej:1:64 fa:1:62 ?ad:1:60 ha:.5:59 sof:2.5:57"]),
"ole":(108,"B...B.t.B...B.tt","..x...x...x.x.x.",["?o:.5:60 le:1.5:64 ?o:.5:62 le:1.5:65 ?o:.5:64 le:1:62 Xej:1:60 fa:1.5:62","?o:.5:60 le:1.5:64 ?o:.5:62 le:1.5:60 ja:.5:59 Rok:1:60 ?o:.5:59 le:2:57"]),
}
def say(s):
    w=subprocess.run(["espeak-ng","-v","he","-s","120","-p","40","--stdout","[["+s[0]+"'"+s[1:]+"]]" if s[0] not in "aeiou" else "[['"+s+"]]"],capture_output=True).stdout
    x,r=sf.read(io.BytesIO(w)); x=x if x.ndim==1 else x[:,0]
    i=np.where(np.abs(x)>.01)[0]; x=x[i[0]:i[-1]+1]
    return resample(x,int(len(x)*SR/r)).astype(np.float64)
def analyse(s):
    x=say(s); f,t=pw.harvest(x,SR,f0_floor=60,f0_ceil=300); return f,pw.cheaptrick(x,f,t,SR),pw.d4c(x,f,t,SR)
def sing(an,dur,note,prev,warp,rng):
    f,sp,ap=an; n=max(8,int(dur*200)); m=len(f); v=np.where(f>0)[0]
    a,b=(v[0]+2,v[-1]) if len(v)>5 else (0,m-1)
    # עיצורים נשארים קצרים, והתנועה נמתחת
    mid0=a+int((b-a)*.35); mid1=max(mid0+1,a+int((b-a)*.65)); tail=m-mid1
    if m<n: idx=np.concatenate([np.arange(mid0),np.linspace(mid0,mid1,n-mid0-tail) if n>mid0+tail else [],np.arange(mid1,m)])
    else: idx=np.linspace(0,m-1,n)
    idx=np.interp(np.linspace(0,1,n),np.linspace(0,1,len(idx)),idx).round().astype(int).clip(0,m-1)
    tt=np.arange(n)/200; semi=note+(prev-note)*np.exp(-tt/.035)+.22*np.sin(2*np.pi*(5+rng.random())*tt+rng.random()*6)*np.clip(tt*3,0,1)
    f0=440*2**((semi-69)/12); un=f[idx]<=0; f0[un]=0
    k=sp.shape[1]; q=np.clip(np.arange(k)/warp,0,k-1).astype(int)
    y=pw.synthesize(f0,sp[idx][:,q].copy(order='C'),ap[idx].copy(order='C'),SR)
    e=int(.012*SR); y[:e]*=np.linspace(0,1,e); y[-e:]*=np.linspace(1,0,e); return y
def ring(buf,pos,y,g):
    np.add.at(buf,(np.arange(len(y))+int(pos))%len(buf),y*g)
def make(name):
    bpm,dr,cl,lines=SONGS[name]; notes=[n for l in lines for n in L(l)]; beat=60/bpm
    for l in lines: assert abs(sum(n[1] for n in L(l))-8)<1e-6,(name,l)
    N=int(round(8*len(lines)*beat*SR)); rng=np.random.default_rng(5); lib={s:analyse(s) for s in {n[0] for n in notes}}
    out=[np.zeros(N),np.zeros(N)]
    VO=26
    for v in range(VO):
        warp=rng.uniform(.9,1.14); det=rng.normal(0,.13); octv=12 if v%6==5 else (-12 if v%6==4 else 0); pan=rng.random(); lag=rng.normal(.02,.022); pos=0; prev=notes[-1][2]
        for s,b,nt in notes:
            y=sing(lib[s],b*beat*.97,nt+det+octv-5,prev+det+octv-5,warp,rng); y/=np.sqrt(np.mean(y**2))+1e-6
            p=(pos*beat+lag+rng.normal(0,.01))*SR; ring(out[0],p,y,np.cos(pan*1.57)); ring(out[1],p,y,np.sin(pan*1.57)); pos+=b; prev=nt
    T=np.arange(int(.5*SR))/SR
    big=np.sin(2*np.pi*(52*T+9*(1-np.exp(-T*28))))*np.exp(-T*9)+.25*rng.normal(size=len(T))*np.exp(-T*90)
    tom=np.sin(2*np.pi*(125*T+5*(1-np.exp(-T*35))))*np.exp(-T*13)+.3*rng.normal(size=len(T))*np.exp(-T*70)
    steps=int(16*len(lines)); D=np.zeros(N)
    for i in range(steps):
        p=i*beat/2*SR; c=dr[i%len(dr)]
        if c=='B': ring(D,p,big,9)
        elif c=='t': ring(D,p,tom,6)
        if cl[i%len(cl)]=='x':
            for _ in range(24): ring(D,p+abs(rng.normal(.012,.014))*SR,rng.normal(size=900)*np.exp(-np.arange(900)/130),.9)
    bed=sosfilt(butter(2,[350,2400],'band',fs=SR,output='sos'),rng.normal(size=N)); 
    R=int(1.5*SR); res=[]
    for ch in range(2):
        dry=out[ch]*.75+D; ir=rng.normal(size=R)*np.exp(-np.arange(R)/SR*4.2); ir=sosfilt(butter(2,[200,4200],'band',fs=SR,output='sos'),ir); ir/=np.sqrt(np.sum(ir**2))
        wet=fftconvolve(np.tile(dry,2),ir)[N:2*N]  # זנב ההדהוד עובר מסוף הלולאה לתחילתה
        res.append(dry*.62+wet*.6+bed*.5)
    y=np.stack(res,1); y=np.tanh(y/np.percentile(np.abs(y),99.3)*.8); y*=.92/np.abs(y).max()
    sf.write(f"{HERE}/../audio/{name}.ogg",y,SR,format="OGG",subtype="VORBIS")
    # בדיקה: גובה הצליל של קול יחיד מול התווים
    err=[]
    for s,b,nt in notes:
        z=sing(lib[s],max(b*beat,.3),nt-5,nt-5,1,rng); f,_=pw.harvest(z,SR); f=f[f>0]
        if len(f)>4: err.append(abs(69+12*np.log2(np.median(f)/440)-(nt-5)))
    return f"{name}: {N/SR:.2f}s, pitch error median {np.median(err):.2f} semitones, {len(err)}/{len(notes)} syllables voiced, peak {np.abs(y).max():.2f}"
if __name__=="__main__":
    with ProcessPoolExecutor(4) as ex:
        for r in ex.map(make,SONGS): print(r)
