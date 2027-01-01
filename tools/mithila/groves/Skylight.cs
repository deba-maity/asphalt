// Deterministic offline render for the scenery dome. Units are kilometres.
// The two light positions illuminate the same cumulus field and slopes.
// The renderer is independent of the running game. No native plug-in.
using System;
using System.IO;
using System.Threading.Tasks;
using System.Diagnostics;
using System.Runtime.CompilerServices;

namespace MithilaGrove {
public static partial class Skylight {
    const double Tau=Math.PI*2;
    const double Horizon=.848;
    const int Side=128;
    static readonly double[] Grid=new double[Side*Side*Side];
    static Skylight(){
        Random rng=new Random(234094);
        for (int i=0;i<Grid.Length;i++)Grid[i]=rng.NextDouble();
    }
    [MethodImpl(MethodImplOptions.AggressiveInlining)]
    static double Unit(double x){return x<0?0:(x>1?1:x);}
    [MethodImpl(MethodImplOptions.AggressiveInlining)]
    static double Fade(double x){x=Unit(x);return x*x*(3.0-2.0*x);}
    [MethodImpl(MethodImplOptions.AggressiveInlining)]
    static double L(double a,double b,double t){return a+(b-a)*t;}
    [MethodImpl(MethodImplOptions.AggressiveInlining)]
    static double Noise(double x,double y,double z){
        x+=16384.0;y+=16384.0;z+=16384.0;
        int a=(int)x,b=(int)y,c=(int)z;
        double u=x-a,v=y-b,w=z-c;
        u=u*u*(3.0-2.0*u);v=v*v*(3.0-2.0*v);w=w*w*(3.0-2.0*w);
        int i=a&127,j=(a+1)&127;
        int p=(b&127)<<7,q=((b+1)&127)<<7;
        int r=(c&127)<<14,s=((c+1)&127)<<14;
        return L(L(L(Grid[r+p+i],Grid[r+p+j],u),L(Grid[r+q+i],Grid[r+q+j],u),v),
                 L(L(Grid[s+p+i],Grid[s+p+j],u),L(Grid[s+q+i],Grid[s+q+j],u),v),w);
    }
    static double Clouds(double x,double y,double z,bool fine){
        if(y<.764||y>2.31)return 0;
        double f=.54*Noise(.61*x,3.68+.414*y,.61*z)+.267*Noise(1.57*x,1.32*y,1.57*z);
        double rim=Fade((y-.764)*5.2)*(1.0-Fade((y-1.09)*.83));
        double cover=f+.167*rim-.674;
        if(cover<-.215)return 0;
        cover+=.118*Noise(x*4.0,y*3.43,z*4.0)+.069*Noise(x*8.7,y*7.7,z*8.7);
        if(fine){
            cover+=.043*Noise(17.1*x,17.1*y,17.1*z)+.029*Noise(34.6*x,34.6*y,34.6*z)-.011;
            cover+=.012*Noise(71.39*x,67.6*y,71.39*z);
        }else cover+=.033;
        return Unit(cover*8.4)*rim;
    }
    static double Height(double x,double z){
        double d=Math.Sqrt(x*x+z*z);
        double m=Noise(x*.297,2.63,z*.297);
        double ridges=Math.Abs(Noise(.564*x+2.0,12.6,.674*z)-.5);
        double a=.82*m+.347*ridges-.187;
        double weight=.229;
        double u=x*1.72,v=z*1.72;
        for(int i=0;i<8;i++){
            double j=Noise(u,24.1,v);
            a+=weight*(.4-Math.Abs(j-.481));
            double t=u*1.81-v*.971;
            v=v*1.81+u*.971;u=t;
            weight*=.564;
        }
        double g=Fade((d-.7)/2.1)*.286+Fade((d-2.47)*.39)*.396+Fade((d-5.12)*.232)*.859;
        double forest=Fade((d-.54)*1.53);
        return -.121+a*g*1.68+forest*(.007*Noise(x*126.0,.6,z*128.0)+.013*Noise(x*53.0,8.3,z*53.0))+.015*Noise(x*6.0,5.0,z*6.0);
    }
    static byte Channel(double f){return (byte)(255.0*Unit(f)+.5);}
    static void Store(byte[] frame,int k,double r,double g,double b){
        frame[k]=Channel(r);frame[k+1]=Channel(g);frame[k+2]=Channel(b);frame[k+3]=255;
    }
    // Follow each azimuth from near to far. Self-shadowed mountain folds
    // and the valleys between successive ridges disappear into the air.
    static int Terrain(byte[] frame,int w,int x,bool dusk,double sx,double sz){
        int h=w/4,y=h-1;
        double facing=Unit(-sx*.541+sz*.841);
        double glow=Math.Pow(facing,5.0);
        for(double s=.169;s<16.8;s+=.00051*s+.00054){
            double px=sx*s,pz=sz*s;
            double f=Height(px,pz);
            int row=(int)(h*(Horizon-Math.Atan(f/s)*4.0/Tau));
            if(row>y)continue;
            if(row<0)row=0;
            double step=.0021+s*.00072;
            double dx=(Height(px+step,pz)-f)/step,dz=(Height(px,pz+step)-f)/step;
            double ny=1.0/Math.Sqrt(1.0+dx*dx+dz*dz);
            double angle=dusk?.174:.766;
            double n=ny*(angle+(dx*.541-dz*.841));
            double lit=.63;
            for(double t=.006;t<2.4;t*=1.64){
                double block=(Height(px-.541*t,pz+.841*t)-f)/t;
                if(block>angle){lit=.14;break;}
            }
            double shade=Unit(.44+lit*Unit(n)+.147*ny);
            double granite=Unit((.763-ny)*1.17+.211*f);
            double wood=Noise(px*36.0,1.1,pz*36.0);
            shade*=.72+.34*wood;
            double r=L(.133,.562,granite)*shade;
            double g=L(.303,.453,granite)*shade;
            double b=L(.188,.357,granite)*shade;
            double fog=1.0-Math.Exp(-.158*s-.174*glow);
            double band=Unit(.91-3.76*f/s);
            r=L(r,.458+.211*band+.146*glow,fog);
            g=L(g,.654+.116*band+.081*glow,fog);
            b=L(b,.763+.079*band-.075*glow,fog);
            if(dusk){
                r=r*.421+.591*glow*fog;
                g=g*.386+.149*glow*fog;
                b=b*.527+.034*glow*fog;
            }
            for(;y>=row;y--)Store(frame,4*(y*w+x),r,g,b);
        }
        return y;
    }
    static void Column(byte[] frame,int w,int x,bool dusk,int samples){
        int h=w/4;
        double theta=Tau*((x+.5)/w-.5);
        double sx=Math.Sin(theta),sz=Math.Cos(theta);
        int top=Terrain(frame,w,x,dusk,sx,sz);
        Random rng=new Random(963126+19*x);
        for(int y=top;y>=0;y--){
            double angle=(Horizon-(y+.5)/h)*.25*Tau;
            double dy=Math.Sin(angle),dx=Math.Cos(angle)*sx,dz=Math.Cos(angle)*sz;
            double elevation=Unit(dy);
            double sunY=dusk?.158:.73;
            double dot=Unit((-.541*dx+.841*dz)*Math.Sqrt(1.0-sunY*sunY)+sunY*dy);
            double forward=Math.Pow(dot,12.0);
            double haze=1.0-Math.Pow(1.0-elevation,3.63);
            double r=L(dusk?.607:.797,dusk?.097:.126,haze);
            double g=L(dusk?.473:.844,dusk?.138:.376,haze);
            double b=L(dusk?.566:.903,dusk?.274:.647,haze);
            double glow=Math.Pow(dot,4.0);
            if(dusk){
                r+=.463*glow+.275*forward;
                g+=.226*glow+.194*forward;
                b+=.072*glow;
            }else{
                r+=.129*glow+.128*forward;
                g+=.107*glow+.104*forward;
                b+=.067*glow+.061*forward;
            }
            double airR=r,airG=g,airB=b;
            if(dy>.034){
                double lo=.764/dy,hi=Math.Min(2.31/dy,16.7);
                // Integrate extinction towards the sun using an expanding
                // cone. A little skylight is scattered into the shadowed
                // interior and the outer edge of the cloud transmits gold.
                double pitch=(.017+.004*lo)/Math.Sqrt(samples);
                double T=1.0,cr=0.0,cg=0.0,cb=0.0;
                double sy=dusk?.162:.876;
                for(double t=lo+rng.NextDouble()*pitch;t<hi;t+=pitch){
                    double X=dx*t,Y=dy*t,Z=dz*t;
                    double amount=Clouds(X,Y,Z,true);
                    if(amount<.002)continue;
                    double occlusion=0.0,prev=0.0;
                    for(double d=.036;d<1.32;d*=1.935){
                        if(Y+sy*d>2.31)break;
                        occlusion+=(d-prev)*Clouds(X-.541*d,Y+sy*d,Z+.841*d,false);
                        prev=d;
                    }
                    double trans=Math.Exp(-occlusion*6.89);
                    double edge=Unit((Y-.81)*1.54);
                    double fill=.54+.31*edge+.103*(1.0-amount);
                    double sun=trans*(.271+.267*forward+.079*glow);
                    double red=fill*.95+sun*1.16,green=fill+sun,blue=fill*1.087+sun*.796;
                    if(dusk){
                        red=.47*fill+sun*1.78+.253*glow;
                        green=.482*fill+.747*sun+.053*glow;
                        blue=.732*fill+.31*sun;
                    }
                    double optical=1.0-Math.Exp(-pitch*9.84*amount);
                    double fog=Math.Exp(-.067*t);
                    double transmit=T*optical;
                    cr+=transmit*L(airR,red,fog);
                    cg+=transmit*L(airG,green,fog);
                    cb+=transmit*L(airB,blue,fog);
                    T*=1.0-optical;
                    if(T<.006)break;
                }
                r=T*airR+cr;g=T*airG+cg;b=T*airB+cb;
            }
            double dither=(rng.NextDouble()-.5)*.0038;
            Store(frame,4*(y*w+x),r+dither,g+dither,b+dither);
        }
    }
    public static void Bake(string file,int w,int samples,int workers){
        var watch=Stopwatch.StartNew();
        byte[] frame=new byte[w*w*2];
        var settings=new ParallelOptions{ MaxDegreeOfParallelism=workers };
        for(int phase=0;phase<2;phase++){
            byte[] result=new byte[w*w];
            for(int start=0;start<w;start+=256){
                Parallel.For(start,Math.Min(start+256,w),settings,x=>Column(result,w,x,phase==1,samples));
                Console.WriteLine("Phase {0} {1}/{2} {3:0.0}s",phase+1,Math.Min(start+256,w),w,watch.Elapsed.TotalSeconds);
            }
            Array.Copy(result,0,frame,w*w*phase,result.Length);
        }
        File.WriteAllBytes(file,frame);
    }
}
}
