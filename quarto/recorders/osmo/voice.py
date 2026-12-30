# voice.py RAW [timeout]: wait until the downlink recording carries voice (RMS > 300 over 0.5 s)
import array, math, os, sys, time
raw, fin = sys.argv[1], time.time() + float(sys.argv[2] if len(sys.argv) > 2 else 60)
pos = 0
while time.time() < fin:
    time.sleep(0.25)
    d = array.array("h", open(raw, "rb").read()[: (os.path.getsize(raw) // 2) * 2])
    while pos + 4000 <= len(d):
        seg = d[pos:pos + 4000]; r = math.sqrt(sum(x * x for x in seg) / 4000)
        if r > 300: print("voice on the downlink (RMS %.0f)" % r); sys.exit(0)
        pos += 4000
print("no voice yet"); sys.exit(1)
