"""Plot the first minute and the full sustained runs using the laptop's exposed sensors."""
import argparse
import json
import sys
from pathlib import Path

ROOT=Path(__file__).resolve().parents[1]
isolated=ROOT/"tools/cache/ramayana-charts"
if isolated.is_dir():sys.path.insert(0,str(isolated))
import matplotlib
matplotlib.use("Agg")
from matplotlib import pyplot as plt
from matplotlib.ticker import MultipleLocator
import numpy as np

def sample(folder,key):
    rows=json.loads((folder/"processes.json").read_text())
    return np.array([(r["seconds"],r["platform"][key]) for r in rows if key in r.get("platform",{})],dtype=float)

def main():
    parser=argparse.ArgumentParser()
    parser.add_argument("legacy");parser.add_argument("campaign");parser.add_argument("roof");parser.add_argument("output",type=Path)
    args=parser.parse_args()
    base=ROOT/"exports/ramayana-evidence"
    runs=[(args.legacy,"Ashen Vow · original 60 FPS","#666f77"),(args.campaign,"Ramayana · campaign 30 FPS","#34786c"),
          (args.roof,"Ramayana · rooftops 30 FPS","#bd622c")]
    fig,axes=plt.subplots(2,2,figsize=(10.3,5.65),sharex="col",gridspec_kw={"width_ratios":[1,1.75]})
    fig.patch.set_facecolor("#faf8f3")
    for row,key in enumerate(["zone_celsius","package_watts"]):
        for col,limit in enumerate([60,1200]):
            ax=axes[row,col]
            ax.set_facecolor("#faf8f3")
            ax.spines[["top","right"]].set_visible(False)
            ax.spines[["bottom","left"]].set_color("#b0afa9")
            ax.tick_params(labelsize=9,color="#aaa79c",labelcolor="#363d3d")
            ax.grid(axis="y",color="#d5d3ca",linewidth=.6)
            for trace,title,color in runs:
                vals=sample(base/trace,key)
                vals=vals[vals[:,0]<=limit]
                x,y=vals.T
                if limit>60:
                    edges=np.arange(0,limit,15.)
                    groups=np.digitize(x,edges)-1
                    bins=np.unique(groups)
                    x=np.asarray([np.mean(x[groups==i]) for i in bins])/60
                    y=np.asarray([np.mean(y[groups==i]) for i in bins])
                ax.plot(x,y,label=title,color=color,linewidth=1.55,alpha=.95)
            ax.set_xlim(0,60 if col==0 else 20)
            ax.xaxis.set_major_locator(MultipleLocator(15 if col==0 else 5))
            if row==1:ax.set_xlabel("Time (seconds)" if col==0 else "Time (minutes)",fontsize=10)
        # The two time scales use the same sensor range.
        lo=min(a.get_ylim()[0] for a in axes[row]);hi=max(a.get_ylim()[1] for a in axes[row])
        for a in axes[row]:a.set_ylim(lo,hi)
    axes[0,0].set_title("First minute",loc="left",fontsize=11,fontweight="bold")
    axes[0,1].set_title("Twenty minutes",loc="left",fontsize=11,fontweight="bold")
    axes[0,0].set_ylabel("Thermal zone (°C)")
    axes[1,0].set_ylabel("CPU package (W)")
    handles,labels=axes[0,0].get_legend_handles_labels()
    fig.subplots_adjust(left=.086,right=.976,bottom=.186,top=.765,hspace=.20,wspace=.17)
    fig.text(.084,.935,"Laptop temperature and package power",fontsize=19,fontweight="bold",color="#182722")
    fig.text(.084,.885,"ThinkPad T14s  ·  Intel Iris Xe  ·  AC power, Balanced  ·  windowless WebGL",fontsize=10.5,color="#3d4d46")
    fig.legend(handles,labels,loc="lower center",bbox_to_anchor=(.51,.070),ncol=3,fontsize=9,frameon=False)
    fig.text(.085,.029,"The firmware reports an ACPI thermal zone. Package power includes other activity on the laptop. The 20-minute view uses 15-second means.",fontsize=8.2,color="#4f5553")
    args.output.parent.mkdir(parents=True,exist_ok=True)
    fig.savefig(args.output,dpi=150,facecolor=fig.get_facecolor())
    plt.close(fig)

if __name__=="__main__":main()
