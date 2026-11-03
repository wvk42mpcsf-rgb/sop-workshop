
import os, json, math, subprocess, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter
T='.'
UPS=['game/cutscenes-v2/up','game/cutscenes-nov3/up',T+'/sprites']
FONTMAP={'mono':'RobotoMono','serif':'Garamond','bodoni':'Bodoni','tech':'Michroma','goth':'GrenzeGotisch','fond':'Fondamento','fred':'FredokaOne',
 'creep':'Creepster','bang':'Bangers','marker':'PermanentMarker','code':'Code','antique':'Garamond','scifi':'Michroma','sarp':'Michroma','cinzel':'Cinzel'}
def imgpath(k):
    for u in UPS:
        p=f'{u}/{k}.png'
        if os.path.exists(p): return p
    raise FileNotFoundError(k)
_src={}; _fc={}; _gr={}
def getsrc(k):
    if k not in _src:
        im=Image.open(imgpath(k)).convert('RGBA')
        if max(im.size)>512: im=im.resize((512,int(512*im.size[1]/im.size[0])),Image.BILINEAR)
        _src[k]=im
    return _src[k]
def font(name,px):
    key=(name,px)
    if key not in _fc: _fc[key]=ImageFont.truetype(f'{T}/fonts/{FONTMAP.get(name,"Garamond")}.ttf',max(4,px))
    return _fc[key]
def gradmask(kind,w,h):
    if kind in('x','y'):
        n=w if kind=='x' else h; v=1-np.abs(np.linspace(-1,1,n))
    else:
        n=w if kind=='x1' else h; v=1-np.linspace(0,1,n)
    return np.broadcast_to(v[None,:],(h,w)) if kind in('x','x1') else np.broadcast_to(v[:,None],(h,w))
def render_frame(fr,Wd=640,Hd=360):
    cv=np.zeros((Hd,Wd,3),np.float32)
    cam=fr['cam']; cr,sr=math.cos(math.radians(cam.get('rot') or 0)),math.sin(math.radians(cam.get('rot') or 0))
    for e in sorted(fr['els'],key=lambda e:(e.get('z',1),e.get('i',0))):
        a=e['a']; x,y,s,rot=e['x'],e['y'],e.get('s',0.1),e.get('rot',0) or 0
        if None in (a,x,y,s): continue
        zf=1
        if not e.get('screen'):
            dx,dy=(x-cam['x'])*cam['z'],(y-cam['y'])*cam['z']; x,y=dx*cr-dy*sr,dx*sr+dy*cr; s=s*cam['z']; rot=rot+(cam.get('rot') or 0); zf=cam['z']
        col=np.array(e.get('col') or [1,1,1],np.float32)
        cx,cy=Wd/2+x*Hd,Hd/2+y*Hd
        k=e['k']
        if k=='rect' and e.get('full'):
            cv=cv*(1-a)+col*a; continue
        if k=='text':
            px=int(round((e.get('ts') or 0.05)*zf*Hd))
            if px<3 or px>Hd*4: continue
            f=font(e.get('font','serif'),px); tw,th=int(px*1.6*max(1,len(e['text']))),int(px*1.8)
            L=Image.new('L',(tw,th),0); ImageDraw.Draw(L).text((tw/2,th/2),e['text'],fill=255,font=f,anchor='mm')
            if e.get('scol'):
                pass
            if rot: L=L.rotate(-rot,resample=Image.BICUBIC,expand=True)
            A=np.asarray(L,np.float32)/255*a; RGB=np.broadcast_to(col,A.shape+(3,))
        else:
            w=(e['w']*zf if e.get('w') else s*(e.get('ar') or 1))*Hd; h=(e['h']*zf if e.get('h') else s)*Hd
            iw,ih=int(round(w)),int(round(h))
            if iw<1 or ih<1 or iw>Wd*6 or ih>Hd*6: continue
            if k=='ring':
                tpx=max(1,(e.get('th') or 0.004)*zf*Hd); ss=2
                L=Image.new('L',(iw*ss+int(tpx*ss)+4,ih*ss+int(tpx*ss)+4),0); o=int(tpx*ss/2)+2
                ImageDraw.Draw(L).ellipse((o,o,o+iw*ss,o+ih*ss),outline=255,width=max(1,int(round(tpx*ss))))
                L=L.resize((L.size[0]//ss,L.size[1]//ss),Image.BILINEAR)
                if rot and abs(iw-ih)>1: L=L.rotate(-rot,resample=Image.BICUBIC,expand=True)
                A=np.asarray(L,np.float32)/255*a; RGB=np.broadcast_to(col,A.shape+(3,))
            elif k=='rect':
                if e.get('round'):
                    ss=3; L=Image.new('L',(iw*ss,ih*ss),0); ImageDraw.Draw(L).ellipse((0,0,iw*ss-1,ih*ss-1),fill=255); L=L.resize((iw,ih),Image.BILINEAR)
                    M=np.asarray(L,np.float32)/255
                else: M=np.ones((ih,iw),np.float32)
                if e.get('grad'): M=M*gradmask(e['grad'],iw,ih)
                L=Image.fromarray((M*255).astype(np.uint8))
                if rot: L=L.rotate(-rot,resample=Image.BICUBIC,expand=True)
                A=np.asarray(L,np.float32)/255*a; RGB=np.broadcast_to(col,A.shape+(3,))
            else:
                im=getsrc(e['img']).resize((iw,ih),Image.BILINEAR)
                if rot: im=im.rotate(-rot,resample=Image.BILINEAR,expand=True)
                arr=np.asarray(im,np.float32)/255; A=arr[...,3]*a; RGB=arr[...,:3]*col
        h_,w_=A.shape; x0,y0=int(cx-w_/2),int(cy-h_/2)
        X0,Y0=max(0,x0),max(0,y0); X1,Y1=min(Wd,x0+w_),min(Hd,y0+h_)
        if X1<=X0 or Y1<=Y0: continue
        sa=A[Y0-y0:Y1-y0,X0-x0:X1-x0][...,None]; sr_=RGB[Y0-y0:Y1-y0,X0-x0:X1-x0]
        cv[Y0:Y1,X0:X1]=cv[Y0:Y1,X0:X1]*(1-sa)+sr_*sa
    return Image.fromarray((np.clip(cv,0,1)*255).astype(np.uint8))
def frames(scene,fps=4):
    src=T+f'/lua/{scene}.lua'; out=T+f'/prev/{scene}.jsonl'
    r=subprocess.run(['timeout','-k','5','120','/home/user/tab/work/rbx/lune','run',T+'/lua/harness.luau',T+'/lua/Neo.lua',src,out,str(fps)],capture_output=True,text=True)
    if r.returncode!=0: print(r.stdout[-1500:],r.stderr[-2500:]); return None
    print(r.stdout.strip())
    return [json.loads(l) for l in open(out)]
def contact(imgs,frs,path,cols=6,tw=320):
    th=int(tw*9/16); rows=math.ceil(len(imgs)/cols)
    g=Image.new('RGB',(cols*tw,rows*(th+14)),(40,40,40)); d=ImageDraw.Draw(g)
    for k,(im,f) in enumerate(zip(imgs,frs)):
        x=(k%cols)*tw; y=(k//cols)*(th+14); g.paste(im.resize((tw,th)),(x,y+14)); d.text((x+2,y+1),f"{f['t']:.2f}s",fill=(255,255,0))
    g.save(path,quality=85); return path
