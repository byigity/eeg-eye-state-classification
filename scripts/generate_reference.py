"""Independent NumPy implementation of the six reference predictions.

Run after prepare_data.py; generated local CSV files are ignored by Git.
The reference implementation does not read MATLAB model outputs.
"""
from pathlib import Path
import numpy as np
from scipy.io import loadmat

DATA = Path(__file__).resolve().parents[1] / "src" / "matlab" / "veri"

def features(path):
    d = loadmat(path)
    raw = d["eeg"].astype(float)
    assert int(d["fs"].item()) == 160 and raw.shape == (9600, 3, 40)
    fs, n = 160, np.arange(-160, 161)
    h = np.zeros(321)
    mask = n != 0
    h[mask] = (np.sin(2*np.pi*30*n[mask]/fs)-np.sin(2*np.pi*2*n[mask]/fs))/(np.pi*n[mask])
    h[~mask] = 2*(30-2)/fs
    h *= 0.54 + 0.46*np.cos(np.pi*n/160)
    h /= np.sum(h*np.cos(2*np.pi*10*n/fs))
    w, f = np.hanning(640), np.arange(321) / 4
    x = []
    for r in range(40):
        clean = np.column_stack([np.convolve(v, h, "same") for v in raw[:, :, r].T])
        for j in range(14):
            a = clean[320+j*640:320+(j+1)*640]
            a = a - a.mean(axis=0)
            p = np.abs(np.fft.fft(a*w[:, None], axis=0))**2/(fs*np.sum(w*w))
            p = p[:321]
            p[1:-1] *= 2
            def power(lo, hi):
                return p[(f>=lo)&(f<hi)].sum(axis=0) * 0.25
            theta, alpha, beta = [power(lo, hi)/power(4, 30) for lo, hi in [(4,8),(8,13),(13,30)]]
            x.append(np.r_[np.sqrt((a*a).mean(0)), np.abs(np.diff(a, axis=0)).mean(0),
                           alpha.mean(), theta, alpha, beta])
    x = np.array(x)
    assert np.isfinite(x).all() and np.allclose(x[:,7:10]+x[:,10:13]+x[:,13:16],1)
    return x

def knn(train, labels, test):
    mu, sd = train.mean(0), train.std(axis=0, ddof=1)
    sd[sd == 0] = 1
    a, b = (train-mu)/sd, (test-mu)/sd
    d2 = ((a[None,:,:]-b[:,None,:])**2).sum(2)
    return (labels[np.argsort(d2,axis=1,kind="stable")[:,:5]].sum(1)>2).astype(int)

def predictions(a,b):
    y = np.tile(np.repeat([0,1],14),20)
    ids = np.repeat(np.arange(1,21),28)
    groups = [[6],list(range(6)),list(range(7,16)),[ *range(6), *range(7,16) ],[10,11,12]]
    p = np.zeros((560,5),dtype=int)
    for j,g in enumerate(groups):
        for subject in range(1,21):
            q = ids == subject
            p[q,j] = knn(a[~q][:,g],y[~q],a[q][:,g])
    hold = knn(a[:,7:16],y,b[:,7:16])
    return ids,y,p,hold

if __name__ == "__main__":
    ids,y,p,hold = predictions(features(DATA/"EEG.mat"),features(DATA/"test.mat"))
    for name,array,header in [
        ("kontrol.csv",np.c_[ids,y,p[:,:4]],"id,true,alpha,time,band,combined"),
        ("alfa3.csv",np.c_[ids,y,p[:,4]],"id,true,alpha3"),
        ("yeni20.csv",np.c_[ids+20,y,hold],"id,true,band"),
    ]:
        np.savetxt(DATA/name,array,fmt="%d",delimiter=",",header=header,comments="")
    counts = list((p==y[:,None]).sum(0)) + [int((hold==y).sum())]
    print("Correct counts across six experiments:",counts)
    expected = [412,320,428,403,427,383]
    if counts != expected:
        raise SystemExit("Counts differ from the verified original run; audit data and software.")
