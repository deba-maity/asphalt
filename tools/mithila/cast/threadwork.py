"""A red twisted carrier and a crossing two-strand zari ribbon.
The two halves tile end-to-end, with padding inside each turned edge.
"""
from surface import np,ART,Image,smooth
from math import tau
from scipy.ndimage import gaussian_filter


def ribbon(lower=False):
    h,w=384,1152
    x,y=np.meshgrid((np.arange(w)+.5)/w,(np.arange(h)+.5)/h)
    y=(y-.5)*1.101
    rim=np.abs(y)
    grain=.49*np.cos(tau*(x*72.+y*12.))+.51*np.sin(tau*(x*24.-y*23.))
    cut=.018*grain
    metallic=np.zeros_like(y)
    # Cream pinstripe runs along both hemmed edges. Braid the central cords.
    for line,width,metal in [(.385,.032,.92),(.303,.012,.71)]:
        path=(rim-line+.003*np.sin(92.*tau*x))/width
        strand=np.exp(-path**2)
        cut+=strand*(.139+.023*np.sin(tau*(86.*x+y*8.)))
        metallic=np.maximum(metallic,metal*strand**.62)
    if lower:
        a=tau*x*2.
        for sign in (1.,-1.):
            path=y+sign*.172*np.sin(a)
            slope=.062+.017*np.abs(np.cos(a))
            over=.5+.5*sign*np.tanh(3.*np.cos(a))
            cord=np.exp(-(path/slope)**2)
            glint=np.cos(43.*path)*.5+.5
            cut+=cord*(.086+.14*over+.058*glint)
            metallic=np.maximum(metallic,(.49+.45*over)*cord**.46)
        tip=np.minimum(abs(np.cos(a)),np.ones_like(a))
        seed=np.sqrt((tip*1.92)**2+(y*9.8)**2)
        cut+=.216*np.exp(-seed*seed*1.41)
        metallic=np.maximum(metallic,.95*np.exp(-seed**2*1.18))
    else:
        twist=.5+.5*np.cos(tau*(x*14.+np.abs(y)*2.8))
        contour=1.-smooth(.178,.332,rim)
        cut+=.157*twist*contour
        metallic+=.21*(twist**2)*contour
    cut=gaussian_filter(cut,.67,mode='wrap')
    def slope(axis):
        delta=np.roll(cut,1,axis)-np.roll(cut,-1,axis)
        return .5+.475*np.tanh(delta*6.)
    return np.stack([slope(1),slope(0),metallic],axis=2)


if __name__=='__main__':
    page=np.vstack([ribbon(False),ribbon(True)])
    output=Image.fromarray(np.uint8(np.clip(page,0,1)*255.)).resize((384,256),Image.Resampling.LANCZOS)
    output.save(ART/'road-armlet.webp',lossless=True,method=6)
