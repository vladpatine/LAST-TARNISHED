import math, random, struct, wave
from pathlib import Path
q=random.Random(9029)
rate=24000
level=0
phase=0
pack=[]
for i in range(int(rate*.65)):
    t=i/rate
    phase+=2*math.pi*(42+81*math.exp(-t*32))/rate
    salt=q.uniform(-1,1)
    level=.59*level+.41*salt
    hit=(.84*math.sin(phase)*math.exp(-t*12)+.41*level*math.exp(-t*24)+.13*math.sin(3.2*phase)*math.exp(-t*13))*min(1,t/.0018)
    rock=.14*level*(math.exp(-abs(.093-t)*48)+.64*math.exp(-abs(.18-t)*56))*math.exp(-t*4)
    pack.append(struct.pack("<h",round(max(-.9,min(.9,hit+rock))*32767)))
with wave.open(str(Path("assets/audio/boar027/stomp029.wav")),"wb") as out:
    out.setparams((1,2,rate,0,"NONE","not compressed"))
    out.writeframes(b"".join(pack))
