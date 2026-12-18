"""Maakt de beltoon en het icoon. Enkel nodig als je ze wilt aanpassen."""
import array, math, struct, wave, zlib

RATE = 22050
def sample(t):
    c = t % 3.0                      # 2 s rinkelen, 1 s stilte
    k = c % 0.05                     # 20 klepelslagen per seconde
    env = math.exp(-k * 18) if c < 2 else math.exp(-(c - 2) * 9) * 0.5
    base = 1050 if int(c / 0.05) % 2 else 1320
    return env * sum(a * math.sin(2 * math.pi * base * m * t) for m, a in ((1, .5), (2.76, .3), (5.4, .12)))
pcm = array.array("h", (int(30000 * sample(i / RATE)) for i in range(RATE * 27)))
with wave.open("App/ring.wav", "wb") as w:
    w.setnchannels(1); w.setsampwidth(2); w.setframerate(RATE); w.writeframes(pcm.tobytes())

N = 1024
holes = [(512 + 290 * math.cos(math.radians(30 * i - 90)), 512 + 290 * math.sin(math.radians(30 * i - 90))) for i in range(10)]
def mix(a, b, f): return tuple(round(x + (y - x) * f) for x, y in zip(a, b))
def cover(d): return max(0.0, min(1.0, d + .5))
DARK, RED = (24, 8, 11), (220, 30, 40)
raw = bytearray()
for y in range(N):
    raw.append(0)
    for x in range(N):
        r = math.hypot(x - 512, y - 512)
        c = mix(DARK, RED, cover(420 - r))
        c = mix(c, DARK, cover(175 - r))
        c = mix(c, RED, cover(60 - r))
        if 190 < r < 390:
            c = mix(c, DARK, cover(64 - min(math.hypot(x - a, y - b) for a, b in holes)))
        raw += bytes(c)
def chunk(t, d): return struct.pack(">I", len(d)) + t + d + struct.pack(">I", zlib.crc32(t + d))
with open("App/Assets.xcassets/AppIcon.appiconset/icon.png", "wb") as f:
    f.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", struct.pack(">IIBBBBB", N, N, 8, 2, 0, 0, 0)) + chunk(b"IDAT", zlib.compress(bytes(raw), 9)) + chunk(b"IEND", b""))
