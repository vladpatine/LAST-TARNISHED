"""Estimate the music/ambience gap after phone-sized bandwidth and mixer gains."""
import array, math, re, sys, wave
from pathlib import Path
root = Path(__file__).resolve().parents[2]
sys.path.append(str(root))
code = (root/'scripts/audio/dungeon_audio.gd').read_text(encoding='utf8')

def band_rms(filename,cut_lo=370,cut_hi=3900):
    with wave.open(str(filename),'rb') as f:
        assert f.getsampwidth() == 2
        pcm=array.array('h',f.readframes(f.getnframes()))
        rr=f.getframerate()
    a=1-math.exp(-math.tau*cut_lo/rr); b=1-math.exp(-math.tau*cut_hi/rr)
    bass=low=power=0.
    for n in pcm:
        bass+=a*(n-bass); upper=n-bass
        low+=b*(upper-low)
        power+=low*low
    return 20*math.log10(math.sqrt(power/len(pcm))/32768)

def gains(tag):
    line=re.search(r'var '+tag+r' := \{(.*?)\}',code).group(1)
    return {k:float(v) for k,v in re.findall(r'"([a-z_]+)":(-?[0-9.]+)',line)}
folder=root/'assets/audio/act025'
s=gains('score_levels'); a=gains('field_levels')
gaps=[]
for k in s:
    level_score=band_rms(folder/f'score_{k}.wav')+s[k]+20*math.log10(.80)
    level_field=band_rms(folder/f'field_{k}.wav')+a[k]+20*math.log10(.72)
    gap=level_score-level_field; gaps.append(gap)
    print(k, f'music {level_score:.1f} dBFS / field {level_field:.1f} dBFS / gap {gap:.1f} dB')
assert min(gaps) >= 10.0, gaps
old=root/'assets/audio/act026_foley'
new=root/'assets/audio/act027_foley'
for k, a0,a1 in [('swing',-13.5,-16),('bone',-8,-12),('armor',-9,-13),('block',-8.5,-12.5),('flesh',-8.5,-12.5)]:
    vals=[(band_rms(new/p.name)+a1)-(band_rms(p)+a0) for p in old.glob(k+'_*.wav') if (new/p.name).is_file()]
    print(k, 'delta range', round(min(vals),1), round(max(vals),1), 'dB')
    assert max(vals) <= -2.5, (k,vals)
print('PASS: actual WAV phone-band envelope and mixer gain')

