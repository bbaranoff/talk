#!/usr/bin/env python3
# iqcap.py OUTDIR: live capture of the bridge's I/Q FIFOs (pont/record.py), for the FFT / waterfall video.
#   /tmp/iq_fft_ms.fifo  uplink   = bursts of the TI ROM (the phone), GMSK-modulated by the bridge
#   /tmp/iq_fft.fifo     downlink = bursts of the BTS, GMSK-modulated by the bridge
# complex64, 4 samples per symbol, one TDMA frame = 5000 samples (40000 bytes) per write.
# Stores per frame, not the raw I/Q (8.7 MB/s per direction): OUTDIR/iq_<dir>.t (float64 wall time)
# and OUTDIR/iq_<dir>.f16 (float16 rows: 512-bin spectrum in dB, then 200-bin power envelope in dB).
import os, stat, sys, time, select
import numpy as np
out = sys.argv[1]
FR = 40000; N = 512; SEG = 8
win = np.hanning(N).astype(np.float32)
OFFS = np.linspace(0, 5000 - N, 10).astype(int)
dirs = {"ul": os.environ.get("IQCAP_UL", "/tmp/iq_fft_ms.fifo"), "dl": os.environ.get("IQCAP_DL", "/tmp/iq_fft.fifo")}
fd, buf, ft, ff = {}, {}, {}, {}
for d in dirs:
    buf[d] = b""; ft[d] = open(f"{out}/iq_{d}.t", "ab"); ff[d] = open(f"{out}/iq_{d}.f16", "ab")
def ouvrir(d, p):
    try:
        if stat.S_ISFIFO(os.stat(p).st_mode):
            fd[d] = os.open(p, os.O_RDWR | os.O_NONBLOCK)   # RDWR: no EOF, the writer always finds a reader
            print(f"iqcap: {d} <- {p}", flush=True)
    except OSError:
        pass
def ligne(x):
    # 10 windows of 512 spread over the whole frame (5000 samples): every timeslot counts, TS7 included
    seg = np.stack([x[i:i + N] for i in OFFS])
    sp = np.fft.fftshift(np.fft.fft(seg * win, axis=1), axes=1)
    spec = 10 * np.log10(np.mean(np.abs(sp) ** 2, axis=0) / N + 1e-12)
    env = 10 * np.log10(np.mean(np.abs(x[:5000].reshape(200, 25)) ** 2, axis=1) + 1e-12)
    return np.concatenate([spec, env]).astype(np.float16)
while True:
    for d, p in dirs.items():
        if d not in fd:
            ouvrir(d, p)
    if not fd:
        time.sleep(0.2); continue
    r, _, _ = select.select(list(fd.values()), [], [], 0.2)
    now = time.time()
    for d, f in list(fd.items()):
        if f not in r:
            continue
        try:
            c = os.read(f, 1 << 20)
        except BlockingIOError:
            continue
        buf[d] += c
        n = len(buf[d]) // FR
        if not n:
            continue
        rows, ts = [], []
        for i in range(n):
            x = np.frombuffer(buf[d][i * FR:(i + 1) * FR], dtype=np.complex64)
            rows.append(ligne(x)); ts.append(now - (n - 1 - i) * 0.004615)
        buf[d] = buf[d][n * FR:]
        ff[d].write(np.stack(rows).tobytes()); ft[d].write(np.array(ts).tobytes())
        ff[d].flush(); ft[d].flush()
