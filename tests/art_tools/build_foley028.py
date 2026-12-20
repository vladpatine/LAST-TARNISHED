"""Original close Foley: varied weight, grain and decay, with no ringing pipe tone."""
from pathlib import Path
import array, math as m, random, wave
ROOT=Path(__file__).resolve().parents[2]/'assets/audio/act028_foley'
ROOT.mkdir(parents=True,exist_ok=True)
R=32000
def render(kind,i):
    r=random.Random(12099+i*23+sum(map(ord,kind))*599)
    length={'swing':.166,'mace_swing':.177,'bone':.106,'mace_bone':.128,'flesh':.106,'armor':.117,'block':.119}[kind] + r.uniform(-.02,.018)
    swing=kind.endswith('swing')
    sharp=kind in ('swing','armor','bone')
    modal=kind in ('mace_bone','armor','block')
    tone=r.uniform(77,133); color=r.uniform(.74,1.26)
    launch=r.uniform(.001,.006); body_ms=r.uniform(.009,.026)
    echoes=[(r.uniform(.013,.032),r.uniform(.11,.39)),(r.uniform(.035,.057),r.uniform(.05,.24))]
    bands=[0.,0.,0.,0.]
    filt=[1-m.exp(-m.tau*k/R) for k in (180,920*color,2800*color,5700*color)]
    out=[]
    def env(t,u,d):
        return (1-m.exp(-t/u))*m.exp(-t/d) if t>0 else 0.
    for j in range(int(R*length)):
        t=j/R; raw=r.uniform(-1,1)
        for k in range(4):bands[k]+=filt[k]*(raw-bands[k])
        a,b,c,d=bands[0],bands[1]-bands[0],bands[2]-bands[1],bands[3]-bands[2]
        if swing:
            z=t/(length*(.34+.02*(i%5)))
            pressure=z**6*m.exp(6-6*z)
            y=pressure*(b*(.90 if sharp else 1.35)+c*(.7 if sharp else .24)+d*.17+a*.48)
            y+=env(t-length*.37,.007,.023)*(.23*a+.28*b)
        else:
            t0=t-launch
            thump=env(t0,.003,body_ms)
            y=thump*(.92*b+.58*a)+env(t0,.0008,.006)*(c*(.68 if sharp else .33)+d*.16)
            for delay,gain in echoes:
                y+=env(t0-delay,.0014,.009)*(c*.27+b*.75)*gain
            if modal:y+=.22*thump*m.sin(m.tau*(tone*t0-71*t0*t0))
            if kind=='armor':y+=.064*env(t0,.0011,.0048)*m.sin(m.tau*(622+47*i)*t0)
        out.append(y*max(0,min(1.0,t/.002,(length-t)/.027)))
    peak=max(map(abs,out)); target=(.35 if swing else .45)*r.uniform(.81,1.0)
    pcm=array.array('h',(round(32767*target*y/peak) for y in out))
    with wave.open(str(ROOT/f'{kind}_{i}.wav'),'wb') as f:
        f.setparams((1,2,R,len(pcm),'NONE','not compressed'));f.writeframes(pcm.tobytes())
for kind in ('swing','mace_swing','bone','mace_bone','flesh','armor','block'):
    for i in range(7):
        render(kind,i)

