"""Cut the project's original 80-second WAV reel into four gapless game loops."""
from pathlib import Path
import subprocess
import sys
import wave
import numpy as np

def prepare(source):
    out = Path(__file__).resolve().parents[1]/"game"/"audio"
    out.mkdir(exist_ok=True)
    with wave.open(str(source),"rb") as stream:
        hz = stream.getframerate()
        assert stream.getsampwidth() == 2 and stream.getnframes() == hz*80
        data = np.frombuffer(stream.readframes(stream.getnframes()),"<i2").astype(float).reshape(-1,stream.getnchannels())/32768
        channels = stream.getnchannels()
    for i, name in enumerate(["water", "forest", "steps", "rain"]):
        start = round((i*20 + .472)*hz)
        end = round(((i+1)*20 - .445)*hz)
        buf = data[start:end].copy()
        buf -= buf.mean(axis=0)
        count = round([1.803,2.47,1.611,2.83][i]*hz)
        x = np.linspace(0,np.pi/2,count)[:,None]
        tail = np.cos(x)*buf[-count:] + np.sin(x)*buf[:count]
        body = np.vstack((buf[count:-count],tail))
        body *= min(.84/np.max(np.abs(body)),.073/np.sqrt((body**2).mean()))
        print(name, "seconds", round(len(body)/hz,2), "rms", round(float(np.sqrt((body**2).mean())),4), "peak", round(float(abs(body).max()),3))
        subprocess.run(["ffmpeg","-loglevel","error","-y","-f","f32le","-ar",str(hz),"-ac",str(channels),"-i","-","-c:a","libvorbis","-q:a","5",str(out/(name+".ogg"))],input=body.astype("<f4").tobytes(),check=True)
if __name__ == "__main__":
    prepare(sys.argv[1])
