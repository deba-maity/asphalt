"""The storm on the Sarayu, an owl-sized gap in the rain, then
the resonance of a clay jar as the water drives air through its neck."""
from foley import *


def rain():
    channels=[]
    t=time(14.)
    gust=filtered(t,44.,226.)*.078
    for channel in range(2):
        wind=.567+.13*np.sin(1.712*t+.451*channel)+.216*np.cos(.687*t)
        bed=gust+filtered(t,309.,2390.)*.117+filtered(t,2600.,9080.)*.173
        bed*=.55+.41*wind
        # Close impacts and bright individual strokes on wet leaves.
        short=time(.064)
        sounds=[]
        for i in range(37):
            pitch=pick(450,2010)
            pitch2=pitch*pick(1.26,3.37)
            grain=filtered(short,pitch,pitch2)*burst(short,pick(.004,.021),.00036)
            grain+=.53*modes(short,[pitch*.91,pitch2*.76],.012,.0018)
            sounds.append(grain)
        for i in range(3850):
            when=pick(.0,14.)
            amp=pick(.019,.413)*wind[round(when*FS)%len(t)]
            add(bed,sounds[i%37]*amp,when)
        for i in range(72):
            when=pick(.0,14.)
            add(bed,sounds[i%37]*pick(.417,.911),when)
        ramp=np.linspace(.0,tau*.25,FS)
        bed[:FS]=bed[:FS]*np.sin(ramp)+bed[-FS:]*np.cos(ramp)
        channels.append(bed[:-FS])
    write('rain',np.stack(channels,axis=-1),.691,True)


def thunder():
    t=time(5.738)
    ground=filtered(t,37.,101.,3)*burst(t,2.16,.39)
    for i in range(17):
        u=pick(.0,1.)
        delay=.091+u*u*3.141
        tail=time(1.93)
        sound=filtered(tail,51.,216.)*burst(tail,pick(.163,.481),.031)
        sound+=filtered(tail,264.,651.)*burst(tail,.178,.014)*.166
        add(ground,sound*(.827-u*.51),delay)
    add(ground,filtered(t,319.,1291.)*burst(t,.141,.019)*.33,.106)
    write('roll',np.tanh(ground*.624)*np.cos(tau*t/23.)**.579,.739)


def pitcher():
    t=time(2.419)
    y=filtered(t,212.,841.)*.163*burst(t,.834,.057)
    bubbles(y,1.561,.022,553,.158)
    for i in range(9):
        at=.042+.199*i
        base=(133.+(i+1)**1.69*4.18)
        close=time(.39)
        gulp=base*tau*close*(1.-.14*np.exp(-close/.061))
        cavity=np.sin(gulp)+.441*np.sin(gulp*1.93)+.184*np.sin(gulp*3.46)
        shell=modes(close,[287.,541.,1289.],.11,.014)
        thump=filtered(close,183.,721.)*burst(close,.029,.002)
        sound=(.696*cavity+.343*shell)*burst(close,.11,.019)+.236*thump
        add(y,sound*pick(.316,.781),at+pick(-.026,.041))
    write('pitcher',y,.731)


if __name__=='__main__':
    rain()
    thunder()
    pitcher()
