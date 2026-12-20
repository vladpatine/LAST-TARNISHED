"""Build deterministic, unlicensed-sample-free close combat Foley for Act I."""
import math, random, wave, array
from pathlib import Path

RATE = 32000
ROOT = Path(__file__).resolve().parents[2] / "assets/audio/act026_foley"
ROOT.mkdir(parents=True, exist_ok=True)
TAU = math.tau

def env(t, start, attack, tail):
    x=t-start
    return (1.0-math.exp(-x/attack))*math.exp(-x/tail) if x>0 else 0.0

def tone(t, hz, end_hz, delay=0):
    t=max(0,t-delay)
    return math.sin(TAU*(hz*t+(end_hz-hz)*t*t/.11))

def render(kind, idx):
    length={'swing':.181,'mace_swing':.195,'bone':.124,'mace_bone':.168,'armor':.151,'block':.133,
            'flesh':.100,'hero_wood':.140,'skeleton_wood':.111,'bone_warrior_wood':.125,
            'armored_knight_wood':.134,'boss_fire':.83,'boss_raise':.81,'boss_strike':.35}[kind]
    rng=random.Random(30091 + 337*idx + sum(ord(x)*(j+1) for j,x in enumerate(kind)))
    drift=[.90,1.03,1.12,.97][idx%4]
    nav=[0.0]*5
    hz=[95,380,1020,3070,6560]
    a=[1-math.exp(-TAU*f/RATE) for f in hz]
    pulses=[(.001 + idx*.0017,1),(.011+idx*.0019,.72),(.023+idx*.0009,.49),(.038+idx*.0015,.25)]
    data=[]
    for i in range(round(length*RATE)):
        t=i/RATE
        white=rng.uniform(-1,1)
        for k in range(len(nav)):
            nav[k]+=a[k]*(white-nav[k])
        rum=nav[0]; grav=nav[1]-nav[0]; body=nav[2]-nav[1]
        grit=nav[3]-nav[2]; high=white-nav[3]; air=nav[4]-nav[2]
        if kind=="swing":
            center=.063 + idx*.004; shape=(t/center)**4*math.exp(4-4*t/center)
            cloth=env(t,.004,.010,.050)
            y=shape*(air*(1.25-.48*(t/length)) + .46*body + .16*high)
            y+=cloth*(.25*grit+.30*body)
        elif kind=="mace_swing":
            center=.067 + idx*.003; shape=(t/center)**4*math.exp(4-4*t/center)
            y=shape*(.35*air+.80*body+.68*grav+.17*rum)+env(t,.035,.009,.037)*(.4*grit+.18*high)
        elif kind in {"bone","mace_bone"}:
            # Separate cartilage snap, granular fracture and fragments shedding.
            heavy=kind=="mace_bone"
            crack=sum(amp*env(t,st,.00028,.0040 + j*.0017) for j,(st,amp) in enumerate(pulses))
            knock=env(t,.0006,.0016,.026 if heavy else .018)
            crumble=env(t,.012,.0040,.028)
            y=crack*(.92*high + .85*grit + .45*body)
            y+=knock*((.58 if heavy else .22)*tone(t,162*drift,91*drift)+.66*grav+.60*body)
            y+=crumble*(.67*grit+.30*body)*(.65+.35*math.sin(TAU*(87+idx*11)*t)**2)
        elif kind=="armor":
            # A flat steel edge scrapes a plate. Inharmonic upper modes die in milliseconds,
            # not a stable fundamental/long pipe ring.
            scrape=env(t,.002,.0006,.020)+.44*env(t,.014+idx*.003,.002,.025)
            ring=0
            for j,(f,w,tau) in enumerate([(1350,.20,.022),(2149,.15,.020),(3379,.10,.012),(4567,.06,.016),(5771,.07,.009)]):
                ring+=w*math.sin(TAU*f*drift*t + j*1.7)*env(t,.001,.00055,tau)
            slap=env(t,.001,.00085,.012)
            y=scrape*(.88*high+.74*grit)+ring+slap*(.21*tone(t,293*drift,161*drift)+.50*body)
        elif kind=="block":
            # The broad shield absorbs most of the edge. Wood thump, very short rim scrape, a second grip rattle.
            thump=env(t,.001,.001,.024); snap=env(t,.001,.00030,.008); wrist=env(t,.026+idx*.002,.0008,.016)
            y=thump*(.66*tone(t,144*drift,88*drift)+.79*grav+.44*body) + snap*(.80*grit+.28*high)
            y+=wrist*(.65*body+.19*high)
        elif kind=="flesh":
            bite=env(t,.001,.00048,.009); soft=env(t,.001,.0013,.023)
            y=bite*(.9*grit+.47*high) + soft*(.30*tone(t,114*drift,76*drift) + .88*body+.53*grav)
            y+=env(t,.009+idx*.003,.003,.011)*(.40*grit+.73*body)
        elif kind.endswith("_wood"):
            human=kind=="hero_wood"; armored=kind=="armored_knight_wood"; weight=1.0 if human or armored else .60
            first=env(t,.001,.0008,.015+weight*.009); heel=env(t,.018+.002*idx,.001,.016); rub=env(t,.030,.007,.024)
            y=first*(.60*weight*tone(t,(124 if weight>0.8 else 198)*drift,83*drift)+.48*grav+.76*body+.27*grit)
            y+=heel*(.20*tone(t,174*drift,112*drift)+.60*body+.22*high)+rub*(.73*grit+.22*body)
            if armored: y+=env(t,.016,.0006,.014)*(.25*high+.13*tone(t,1587*drift,1435*drift))
        elif kind=="boss_fire":
            accel=(1-math.exp(-t/.05))*math.exp(-t/.20)
            flame=env(t,.085,.022,.26)
            fb=sum(env(t,o,.001,.010)*w for o,w in [(.093,.31),(.108,.26),(.15,.19),(.22,.3),(.28,.19),(.36,.22)])
            y=accel*(.68*tone(t,102,64)+.81*rum+.47*grav)+flame*(.48*body+.57*grit+.38*high)+fb*grit
        elif kind=="boss_strike":
            hit=env(t,.003,.0017,.054); gritty=env(t,.004,.0015,.029); after=env(t,.062,.006,.081)
            y=hit*(.76*tone(t,81,53)+.77*rum+.52*grav)+gritty*(.87*grit+.58*body+.13*high)+after*(.58*grav+.52*body)
        else:
            pull=env(t,.006,.036,.21)
            stones=sum(env(t,s,.0017,.031)*w for s,w in [(.035,.45),(.15,.51),(.20,.62),(.31,.44),(.403,.31),(.51,.25)])
            y=pull*(.65*rum+.42*body+.40*tone(t,72,81))+stones*(.92*body+.75*grit+.21*high)
        data.append(y*min(1,i/(.0016*RATE), (length-t)/.016))
    peak=max(abs(x) for x in data)
    target={'swing':.54,'mace_swing':.58,'bone':.71,'mace_bone':.76,'armor':.70,'block':.73,'flesh':.71,'boss_fire':.69,'boss_raise':.65,'boss_strike':.76}.get(kind,.50)
    pcm=array.array("h",(int(32767*target*math.tanh(x/peak*1.38)/math.tanh(1.38)) for x in data))
    with wave.open(str(ROOT/f"{kind}_{idx}.wav"),"wb") as f:
        f.setparams((1,2,RATE,len(pcm),"NONE","not compressed"))
        f.writeframes(pcm.tobytes())

for key,count in {'swing':4,'mace_swing':4,'bone':4,'mace_bone':4,'armor':4,'block':4,'flesh':3,
                  'hero_wood':4,'skeleton_wood':3,'bone_warrior_wood':3,'armored_knight_wood':3,
                  'boss_fire':1,'boss_raise':1,'boss_strike':3}.items():
    for number in range(count): render(key,number)
