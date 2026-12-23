# 비 오는 판 빗소리(assets/audio/rain.wav)를 만든다. 쓰는 법: python3 tools/make-rain-sound.py assets/audio/rain.wav
import wave, random, struct, math, sys
sr=22050; n=sr*3; random.seed(20261224)
lp=0.0; hp_prev=0.0; out=[]
for i in range(n+sr//4):
    x=random.uniform(-1,1)
    lp+=0.35*(x-lp)            # 낮은 쪽만 남기는 거르개
    y=lp-hp_prev*0.0
    if random.random()<0.0025: # 가끔 큰 빗방울
        y+=random.uniform(0.5,0.9)*random.choice([-1,1])
    out.append(y)
fade=sr//4
for i in range(fade):          # 끝을 처음과 섞어 이음매 없이 반복
    t=i/fade
    out[i]=out[i]*t+out[n+i]*(1-t)
out=out[:n]
peak=max(abs(v) for v in out)
with wave.open(sys.argv[1],'wb') as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(sr)
    w.writeframes(b''.join(struct.pack('<h',int(v/peak*0.5*32767)) for v in out))
