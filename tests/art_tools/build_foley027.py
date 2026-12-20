"""Deterministic soft sword contacts; generated original Foley, no external samples."""
import array, math, random, wave
from pathlib import Path
RATE=32000
ROOT=Path(__file__).resolve().parents[2]/'assets/audio/act027_foley'
ROOT.mkdir(parents=True, exist_ok=True)

def burst(t, start, up, tail):
    d=t-start
    return (1-math.exp(-d/up))*math.exp(-d/tail) if d>0 else 0

def sample(kind,n):
    lengths={'swing':.162,'bone':.105,'armor':.122,'block':.110,'flesh':.102}
    dur=lengths[kind]; r=random.Random(872163+n*167+sum(ord(c) for c in kind)*9)
    freq=[90,290,1150,3000,6150]
    aa=[1-math.exp(-math.tau*f/RATE) for f in freq]
    l=[0]*len(freq); out=[]
    modes=[(1143,.18,.007),(1969,.1,.009),(2737,.10,.006),(4153,.059,.005)]
    prev=0.0
    for i in range(round(dur*RATE)):
        t=i/RATE; q=r.uniform(-1,1)
        for k in range(len(l)):l[k]+=aa[k]*(q-l[k])
        low=l[1]-l[0]; body=l[2]-l[1]; grain=l[3]-l[2]; edge=l[4]-l[3]
        snap=burst(t,.002+n*.0004,.00046,.0062)
        smear=burst(t,.003,.0017+n*.00022,.018+n*.001)
        rebound=burst(t,.018+n*.0022,.0014,.014)
        if kind=='swing':
            center=.062+n*.005
            z=t/max(center,.001)
            move=z**4*math.exp(4-4*z)
            y=move*(.62*body+.64*grain+.22*edge)+burst(t,.006,.008,.038)*(.58*body+.32*low)
        elif kind=='bone':
            chaff=(rebound+.42*burst(t,.035+n*.001,.0011,.010))*(.52*grain+.40*body)
            y=snap*(.62*edge+.85*grain+.37*body)+smear*(.32*low+.93*body+.21*grain)+chaff
        elif kind=='armor':
            plate=sum(gain*math.sin(math.tau*f*(.96+n*.027)*t+1.8*k)*burst(t,.002,.00085,tail) for k,(f,gain,tail) in enumerate(modes))
            y=snap*(.52*edge+.66*grain)+smear*(.74*body+.48*grain)+plate+rebound*(.28*grain+.31*body)
        elif kind=='block':
            heel=burst(t,.001,.0010,.025)
            knock=.26*math.sin(math.tau*(111+7*n)*t)*heel
            y=knock+heel*(.83*low+.54*body)+snap*(.39*grain+.16*edge)+rebound*(.25*grain+.52*body)
        else:
            y=snap*(.37*edge+.45*grain)+smear*(.89*body+.56*low)+rebound*(.55*body+.34*grain)
        amp=min(1.0,t/.0018,(dur-t)/.019)
        out.append(y*amp)
    target={'swing':.41,'bone':.58,'armor':.54,'block':.54,'flesh':.57}[kind]
    peak=max(abs(x) for x in out)
    pcm=array.array('h',(round(32767*target*x/peak) for x in out))
    with wave.open(str(ROOT/f'{kind}_{n}.wav'),'wb') as f:
        f.setparams((1,2,RATE,len(pcm),'NONE','not compressed'))
        f.writeframes(pcm.tobytes())

for key,count in {'swing':4,'bone':4,'armor':4,'block':4,'flesh':3}.items():
    for n in range(count):sample(key,n)

