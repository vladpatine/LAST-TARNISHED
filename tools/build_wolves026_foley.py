"""Deterministic original monster foley; no external recordings."""
import array
import math
from pathlib import Path
import random
import wave

OUT = Path(__file__).resolve().parents[1] / "assets" / "audio" / "wolves026"
OUT.mkdir(exist_ok=True, parents=True)
RATE = 32000
TAU = math.tau

def save(name, duration, seed, mode):
    rand = random.Random(seed)
    phase = smooth = fast = last = 0.0
    result = array.array("h")
    for i in range(int(RATE * duration)):
        t = i / RATE
        u = t / duration
        n = rand.uniform(-1, 1)
        smooth += 0.115 * (n - smooth)
        fast += 0.38 * (n - fast)
        if mode == "growl":
            f = 69 + 17 * u + 5 * math.sin(TAU * 8 * t) + 8 * smooth
            env = min(1, t * 13) * (1-u)**0.48
            h = (math.sin(phase)*0.55 + math.sin(phase*2)*0.26 + math.sin(phase*4)*0.09 + math.sin(phase*9)*0.06)
            signal = env * (h * (0.55+0.35*math.sin(TAU*33*t)) + 0.63*smooth + 0.22*fast)
        elif mode == "bite":
            f = 210 - 125 * u + 16*smooth
            env = min(1, t * 195) * math.exp(-18*t)
            signal = env * (0.50 * math.sin(phase) + 0.28*math.sin(phase*3) + 0.22*math.sin(phase*7) + 0.55 * fast)
            signal += min(1, t * 650) * math.exp(-115*t) * (fast-last) * 2.4
        elif mode == "death":
            f = 430 + 100 * math.sin(math.pi * u) - 302 * u + 14*math.sin(TAU*14*t)
            env = min(1, t*36) * (1-u)**1.7
            signal = env * (0.56*math.sin(phase) + 0.28*math.sin(phase*2) + 0.10*math.sin(phase*3) + 0.38*fast)*(0.72+0.28*math.sin(TAU*17*t))
        else:
            f = 103 - 32*u
            env = min(1, t*290)*math.exp(-51*t)
            crackle = (fast-last) * (0.90 if rand.random()<0.09 else 0.32)
            signal = env*(0.28*math.sin(phase) + 0.5*smooth + crackle)
        phase += TAU * f / RATE
        last = fast
        fade = min(1, (duration-t)*150)
        result.append(round(max(-.94,min(.94,signal*fade))*23600))
    with wave.open(str(OUT / (name + ".wav")), "wb") as wf:
        wf.setparams((1,2,RATE,0,"NONE","not compressed"))
        wf.writeframes(result.tobytes())

save("growl", .56, 247, "growl")
save("snap", .23, 114, "bite")
save("whimper", .46, 221, "death")
save("paw_a", .093, 314, "step")
save("paw_b", .087, 599, "step")