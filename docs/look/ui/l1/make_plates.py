"""L1 field plates: the round 3 renders with old HUD, hexes and units painted out (stand-in until the L2 plate).\n  python3 make_plates.py -> ../a/plate_clear.jpg, ../a/plate_moon.jpg"""
import pathlib
import numpy as np, cv2
U=[(345,140,395,255),(382,176,440,292),(535,214,592,304),(590,176,645,292),(745,214,802,304),(795,176,850,292),(935,140,990,255),
(525,295,585,425),(583,337,637,472),(752,294,815,425),(395,378,455,510),(570,428,633,565),(885,378,945,510),(950,428,1015,570),
(215,555,285,662),(312,557,370,662)]
T=[(200,470,320,650),(1000,490,1100,670),(0,360,170,700),(1130,360,1280,700)]
def clean(src,dst):
    im=cv2.imread(src)
    # hex lines
    med=cv2.medianBlur(im,9).astype(int); d=im.astype(int)-med
    lum=d.sum(2)
    hsv=cv2.cvtColor(im,cv2.COLOR_BGR2HSV)
    m=((lum>28)).astype(np.uint8)
    m[:,:]=m* ( (np.arange(800)[:,None]>200)&(np.arange(800)[:,None]<600) )
    m=cv2.dilate(m,np.ones((3,3),np.uint8))
    out=cv2.inpaint(im,m*255,3,cv2.INPAINT_TELEA)
    # units: patch copy
    for (x0,y0,x1,y1) in U:
        x0-=6;y0-=16;x1+=6;y1+=6
        w=x1-x0;h=y1-y0
        for off in (-80,80,-140,140,-200,200,-260,260):
            sx=x0+off
            if sx<0 or sx+w>1280: continue
            if any(not(sx+w<a or sx>c or y1<b or y0>d_) for (a,b,c,d_) in U+T): continue
            break
        else:
            mm=np.zeros(out.shape[:2],np.uint8); mm[y0:y1,x0:x1]=255
            out=cv2.inpaint(out,mm,7,cv2.INPAINT_TELEA); continue
        patch=out[y0:y1,sx:sx+w].astype(np.float32)
        ring=np.concatenate([out[y0:y1,x0-8:x0].reshape(-1,3),out[y0:y1,x1:x1+8].reshape(-1,3)]).astype(np.float32)
        pass
        mask=np.zeros((h,w),np.float32); cv2.ellipse(mask,(w//2,h//2),(w//2-2,h//2-2),0,0,360,1,-1)
        mask=cv2.GaussianBlur(mask,(31,31),0)[...,None]
        out[y0:y1,x0:x1]=(patch*mask+out[y0:y1,x0:x1]*(1-mask)).astype(np.uint8)
    hsv=cv2.cvtColor(out,cv2.COLOR_BGR2HSV)
    ym=((hsv[...,0]>15)&(hsv[...,0]<40)&(hsv[...,1]>90)&(hsv[...,2]>120)).astype(np.uint8)
    ym[:630]=0; ym[668:]=0
    out=cv2.inpaint(out,cv2.dilate(ym,np.ones((5,5),np.uint8))*255,4,cv2.INPAINT_TELEA)
    # top-left HUD box: mirrored right side
    fl=out[:, ::-1]
    m=np.zeros((800,1280),np.float32); m[4:262,0:278]=1; m=cv2.GaussianBlur(m,(21,21),0)[...,None]
    out=(fl*m+out*(1-m)).astype(np.uint8)
    # night ribbon: inpaint
    mm=np.zeros((800,1280),np.uint8); mm[8:64,434:848]=255
    out=cv2.inpaint(out,mm,6,cv2.INPAINT_TELEA)
    # bottom: shadowed flipped wall
    band=out[552:672][::-1]; band=cv2.GaussianBlur(band,(0,0),3)
    bot=np.zeros((120,1280,3),np.uint8); bot[:]= (band[:120]*0.35).astype(np.uint8)
    g=np.linspace(1,0.55,120)[:,None,None]; bot=(bot*g).astype(np.uint8)
    out[672:792]=bot; out[792:]=bot[-1]
    cv2.imwrite(dst,out,[cv2.IMWRITE_JPEG_QUALITY,92])
clean("/mnt/project-files/r3_flip_clear_6503.jpg", str(pathlib.Path(__file__).resolve().parent.parent / "a" / "plate_clear.jpg"))
clean("/mnt/project-files/r3_flip_bloodmoon_6800.jpg", str(pathlib.Path(__file__).resolve().parent.parent / "a" / "plate_moon.jpg"))
