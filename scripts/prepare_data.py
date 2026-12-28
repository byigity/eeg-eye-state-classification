"""Acquire and assemble the two local MAT arrays used by MATLAB.

No data are bundled. With --download, acquire only the 80 resting recordings
from their original PhysioNet provider. Without it, require local EDF files.
"""
import argparse
from pathlib import Path
from concurrent.futures import ThreadPoolExecutor
from urllib.request import Request, urlopen
import numpy as np
from scipy.io import savemat

BASE = "https://physionet.org/files/eegmmidb/1.0.0"
ROOT = Path(__file__).resolve().parents[1]
CHANNELS = ("o1", "oz", "o2")
FS = 160

def read_edf(path):
    """Read first 60 seconds, O1/Oz/O2 in microvolts, from EEGMMIDB EDF+."""
    raw = Path(path).read_bytes()
    header_bytes = int(raw[184:192])
    record_count = int(raw[236:244])
    duration = float(raw[244:252])
    signals = int(raw[252:256])
    if signals != 65 or header_bytes != 256 + 256 * signals or duration != 1:
        raise ValueError(f"Unexpected EEGMMIDB header: {path}")
    fields = []
    pos = 256
    for width in (16, 80, 8, 8, 8, 8, 8, 80, 8, 32):
        fields.append([raw[pos+i*width:pos+(i+1)*width].decode("ascii").strip()
                       for i in range(signals)])
        pos += signals * width
    labels = [x.strip(". ").lower() for x in fields[0]]
    idx = [labels.index(ch) for ch in CHANNELS]
    counts = [int(x) for x in fields[8]]
    if any(counts[i] != FS for i in range(64)):
        raise ValueError(f"Unexpected EEG sampling rate: {path}")
    width = sum(counts)
    values = np.frombuffer(raw, dtype="<i2", offset=header_bytes)
    if len(values) % width:
        raise ValueError(f"Truncated EDF data: {path}")
    records = values.reshape(-1, width)
    if (record_count != -1 and len(records) != record_count) or len(records) < 60:
        raise ValueError(f"Unexpected EDF record count: {path}")
    # EDF lays each one-second record out channel-major.
    arr = records[:60, :64*FS].reshape(60, 64, FS)
    out = np.empty((60*FS, 3), dtype=np.float64)
    for col, channel in enumerate(idx):
        if fields[2][channel] not in ("uV", "µV", "μV"):
            raise ValueError(f"Unexpected physical unit: {path}")
        pmin, pmax = float(fields[3][channel]), float(fields[4][channel])
        dmin, dmax = float(fields[5][channel]), float(fields[6][channel])
        if dmax <= dmin or pmax <= pmin:
            raise ValueError(f"Invalid EDF calibration: {path}")
        digital = arr[:, channel, :].reshape(-1).astype(np.float64)
        # Original subset used identity uV calibration; general EDF conversion
        # is explicit and the original identity case preserves exact samples.
        out[:, col] = digital if (pmin, pmax) == (dmin, dmax) else (
            pmin + (digital - dmin) * (pmax - pmin) / (dmax - dmin))
    return out

def ensure_record(root, subject, run, download):
    folder = f"S{subject:03d}"
    name = f"{folder}R{run:02d}.edf"
    path = root / folder / name
    if not path.exists():
        flat = root / name
        if flat.exists():
            return flat
        if not download:
            raise FileNotFoundError(f"Missing {path}; use --download or supply EDF locally.")
        path.parent.mkdir(parents=True, exist_ok=True)
        url = f"{BASE}/{folder}/{name}"
        request = Request(url, headers={"User-Agent": "EEG-eye-state-reproduction/1.0"})
        pending = path.with_suffix(".edf.part")
        with urlopen(request, timeout=60) as response, pending.open("wb") as target:
            while chunk := response.read(1024 * 1024):
                target.write(chunk)
        # Check the complete header and sample count before moving it in place.
        read_edf(pending)
        pending.replace(path)
    return path

def build(root, out, download=False):
    out.mkdir(parents=True, exist_ok=True)
    for start, name in [(1, "EEG.mat"), (21, "test.mat")]:
        pairs = [(subject, run) for subject in range(start, start + 20) for run in (1, 2)]
        def read_pair(pair):
            return read_edf(ensure_record(root, pair[0], pair[1], download))
        # Keep provider load modest; preserve the exact record ordering.
        if download:
            with ThreadPoolExecutor(max_workers=4) as pool:
                data = list(pool.map(read_pair, pairs))
        else:
            data = [read_pair(pair) for pair in pairs]
        eeg = np.stack(data, axis=2)
        assert eeg.shape == (9600, 3, 40)
        savemat(out / name, {"eeg": eeg, "fs": float(FS)}, do_compression=True)
        print(f"{name}: {eeg.shape}, {FS} Hz, uV")

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--edf-dir", type=Path, default=ROOT / "data" / "raw")
    parser.add_argument("--out", type=Path, default=ROOT / "src" / "matlab" / "veri")
    parser.add_argument("--download", action="store_true", help="Download missing recordings from PhysioNet")
    args = parser.parse_args()
    build(args.edf_dir, args.out, args.download)
