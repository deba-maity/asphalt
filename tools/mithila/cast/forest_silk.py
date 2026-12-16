"""Lakshmana's warm madder, olive and ivory outfit for Mithila."""
from loom import Loom,cv2,np,tau


class GarlandBorder(Loom):
    def stalk(self,y,width,period):
        t=np.arange(-period,self.x+period,1.)
        path=np.stack([t,y+np.sin(t*tau/period)*width],axis=1)
        self.line(path,2.86,236)
        for i in range(-period,self.x+period,int(period/4)):
            z=y+np.sin(i*tau/period)*width
            for sign in [1,-1]:
                w=width*1.31
                self.petal([i,z],[i+period*.149,z+sign*w],width*.343,-sign*2.4,250,True)
            self.dot((i,z),width*.199)
    def scarf(self):
        for y in [6,101,411,506]:
            self.line([(0,y),(self.x,y)],4.6)
        for y in [15,30,94,109,403,418,482,497]:
            self.line([(0,y),(self.x,y)],1.34)
        self.stalk(61,12.8,128)
        self.stalk(450,12.8,128)
        for i in range(-256,self.x+257,256):
            self.blossom(i+75.,252.,65.,7,.19+i*.0003)
            self.petal([i+186.,258.],[i+200.,234.],6.4,-2.4)
            self.petal([i+185.,258.],[i+171.,235.],6.6,2.4)
            self.dot((i+185.,266.),4.1)
        for i in range(-48,self.x+49,48):
            self.blossom(i,22.,5.,5,.42)
            self.blossom(i,490.,5.,5,.42)
            self.dot((i+24,22),2.,215)
            self.dot((i+24,490),2.,215)
    def olive(self):
        self.cords(18.)
        self.cords(239.)
        self.stalk(132.,19.,224)
        for y in [38,77,85,178,186,220]:
            self.line([(0,y),(self.x,y)],3.11 if y in [77,186] else 1.87)
        for x in range(-56,self.x+57,56):
            self.blossom(x,57.,14.,6,.26)
            self.blossom(x+28.,205.,11.,7,.21)


if __name__=='__main__':
    cv2.setNumThreads(1)
    for name,dim,pigment,foil,pattern,seed in [
            ('wrap',(1536,512),[167.,59.,38.],[246.,183.,86.],'scarf',174),
            ('girdle',(1792,256),[82.,86.,36.],[244.,188.,87.],'olive',389),
            ('dhoti',(1024,1024),[215.,186.,138.],[233.,158.,65.],'lower',592)]:
        silk=GarlandBorder(*dim)
        getattr(silk,pattern)()
        silk.finish(name,pigment,foil,seed,'lakshmana','lakshmana')
