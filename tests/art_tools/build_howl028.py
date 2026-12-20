import math, random, struct, wave
from pathlib import Path
assets=Path("assets/audio/wolves026")
rate=24000
for coat,root in (("black",246),("white",316)):
    duration=1.64 if coat=="black" else 1.46
    rng=random.Random(2208 if coat=="black" else 2209)
    n=int(duration*rate)
    phase=0
    noise=0
    samples=[]
    for j in range(n):
        t=j/rate
        x=j/n
        pitch=root*(.75+.31*math.sin(math.pi*x)**.66-.12*x)+math.sin(t*29.0)*4.2+math.sin(t*11.9)*5.8
        phase+=math.tau*pitch/rate
        env=min(1,x/.19)**1.44*max(0,min(1,(1-x)/.31))**1.50
        white=rng.uniform(-1,1)
        noise=.68*noise+.32*white
        harmonics=sum(math.sin(phase*k+.25*math.sin(t*19.0*k)) * f for k,f in enumerate([0,.25,.14,.11,.043,.054,.028,.012]))
        breath=env*(harmonics+noise*.107*(1.22-.51*x))*(.8+.2*math.sin(8.3*t))
        samples.append(breath)
    with wave.open(str(assets/f"howl_{coat}_028.wav"),'wb') as out:
        out.setparams((1,2,rate,0,'NONE','not compressed'))
        out.writeframes(b''.join(struct.pack('<h',int(max(-.99,min(.99,s))*32767)) for s in samples))
