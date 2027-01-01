// Optical depth and two lighting integrals for the lower cloud deck.
// Values are not sRGB. Rays are in kilometres, fixed to the same compass
// as the high cloud atlas. Both phases see the exact same density field.
using System;
using System.IO;
using System.Diagnostics;
using System.Threading.Tasks;

namespace MithilaGrove {
public static partial class Skylight {
    static double Bank(double x,double y,double z,bool fine){
        if(y<.517 || y>2.74)return 0;
        double front=Noise(x*.173+71.4,7.14,z*.184-3.117);
        double baseLevel=.517+.183*Noise(x*.313,1.31,z*.334);
        double h=(y-baseLevel)/(1.024+1.187*front);
        if(h<0||h>=1)return 0;
        double fold=Noise(x*.559+4.36,y*.816+6.11,z*.559);
        double drift=.742*fold+.311*h;
        double shade=Noise(x*1.291+drift,y*1.534+14.7,z*1.291-.57*drift);
        double f=.457*fold+.239*shade+.124*front-.638-.193*h*h;
        if(f<-.249)return 0;
        double lump=Noise(x*3.497+.52*fold,y*4.327,z*3.347);
        double ribs=Noise(x*7.97,y*7.67+.781*lump,z*8.21);
        f+=.146*lump+.081*ribs;
        if(f<-.102)return 0;
        if(fine){
            double small=Noise(x*16.4+.65*ribs,y*17.2,z*15.74);
            double fineCut=Noise(x*36.7,y*39.46+.56*small,z*37.4);
            f+=.042*small+.029*fineCut+.016*Noise(x*79.1,y*76.21,z*79.3);
        }else f+=.037;
        return Unit(10.42*f)*Fade(h*16.72)*Fade((1.0-h)*3.93);
    }

    static double Lit(double x,double y,double z,double elevation,double length){
        double depth=0,previous=0;
        for(double d=.022;d<2.438;d*=1.916){
            if(y+elevation*d>2.74 || depth>.79)break;
            depth+=(d-previous)*Bank(x-.541*length*d,y+elevation*d,z+.841*length*d,false);
            previous=d;
        }
        return Math.Exp(-depth*7.919);
    }

    static void Trace(byte[] data,int width,int height,int x,int samples){
        Random rng=new Random(311319+31*x);
        for(int y=0;y<height;y++){
            double total=0,daylight=0,evening=0;
            for(int i=0;i<samples;i++){
                double u=(i+.5)/samples;
                double v=Math.IEEERemainder((i+1)*.61803398875,1.0);
                double azimuth=Tau*((x+.5+(u-.5)*.841)/width-.5);
                double elevation=(1.0-(y+.5+v*.743)/height)*.962;
                double dx=Math.Sin(azimuth)*Math.Cos(elevation);
                double dz=Math.Cos(azimuth)*Math.Cos(elevation),dy=Math.Sin(elevation);
                double start=.517/dy,end=Math.Min(2.74/dy,19.81);
                double pitch=.0137+.0027*start;
                double trans=1;
                for(double t=start+rng.NextDouble()*pitch;t<end;t+=pitch){
                    double px=dx*t,py=dy*t,pz=dz*t;
                    double cover=Bank(px,py,pz,true);
                    if(cover<.003)continue;
                    double hit=1.0-Math.Exp(-pitch*11.347*cover);
                    double amount=trans*hit*Math.Exp(-.047*t);
                    double rise=Fade((py-.521)*.794);
                    double inside=.107*rise+.061*(1.0-cover);
                    daylight+=amount*(inside+.847*Lit(px,py,pz,.73,.683447));
                    evening+=amount*(inside+.847*Lit(px,py,pz,.158,.987439));
                    total+=amount;
                    trans*=1.0-hit;
                    if(trans<.006)break;
                }
            }
            Store(data,4*(y*width+x),daylight/samples,total/samples,evening/samples);
        }
    }

    public static void Depth(string file,int width,int height,int samples,int workers){
        var watch=Stopwatch.StartNew();
        byte[] data=new byte[4*width*height];
        var queue=new ParallelOptions{MaxDegreeOfParallelism=workers};
        for(int start=0;start<width;start+=128){
            int end=Math.Min(start+128,width);
            Parallel.For(start,end,queue,x=>Trace(data,width,height,x,samples));
            Console.WriteLine("{0}/{1}  {2:0.0}s",end,width,watch.Elapsed.TotalSeconds);
        }
        File.WriteAllBytes(file,data);
    }
}
}
