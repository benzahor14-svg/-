# הופך את logo/logo.png לרשימת מלבנים שהמשחק מצייר לבד (src/Logo.luau), בלי להעלות תמונה
# python3 build/logo.py  (צריך numpy ו-pillow)
import numpy as np
from PIL import Image
src=Image.open('logo/logo.png')
def pack(W,colors):
    H=round(W*src.height/src.width)
    a=np.array(src.convert('RGBa').resize((W,H),Image.LANCZOS).convert('RGBA')); solid=a[...,3]>127
    rgb=Image.fromarray(a[...,:3]); 
    px=np.array(Image.fromarray(a[solid][:,:3][None])); q=Image.fromarray(px).quantize(colors,method=Image.MEDIANCUT,kmeans=3)
    pal=np.array(q.getpalette()[:colors*3]).reshape(-1,3)
    d=((a[...,None,:3].astype(int)-pal[None,None])**2).sum(-1).argmin(-1); d[~solid]=-1
    order=np.argsort([-(d==k).sum() for k in range(len(pal))]); left=solid.copy(); out=[]
    for k in order:
        need=(d==k); allow=left.copy()
        for y in range(H):
            for x in range(W):
                if not need[y,x]: continue
                best=(0,);w=W;h=0
                for yy in range(y,H):
                    if not allow[yy,x]: break
                    r=x
                    while r<W and allow[yy,r] and r-x<w: r+=1
                    w=min(w,r-x); h=yy-y+1
                    c=need[y:y+h,x:x+w].sum()
                    if c>best[0]: best=(c,x,y,w,h)
                _,rx,ry,rw,rh=best; need[ry:ry+rh,rx:rx+rw]=False; out.append((rx,ry,rw,rh,int(k)))
        left&=(d!=k)
    img=np.zeros((H,W,4),np.uint8)
    for x,y,w,h,k in out: img[y:y+h,x:x+w]=(*pal[k],255)
    exp=np.zeros_like(img); exp[solid]=np.c_[pal[d[solid]],np.full(solid.sum(),255)]
    assert (img==exp).all()
    return W,H,pal,out,Image.fromarray(img)
if __name__=='__main__':
    W,H,pal,out,_=pack(240,24)
    data=''.join('%02x%02x%02x%02x%s'%(x,y,w,h,chr(97+k)) for x,y,w,h,k in out)
    open('src/Logo.luau','w').write('-- נוצר על ידי build/logo.py, לא לערוך ביד. כל 9 תווים: X, Y, רוחב, גובה וצבע. מאוחר מצויר מעל מוקדם\nreturn {\n\tWidth = %d, Height = %d,\n\tColors = { %s },\n\tData = "%s",\n}\n'%(W,H,', '.join('0x%02x%02x%02x'%tuple(c) for c in pal),data))
    print(len(out),'rects')
