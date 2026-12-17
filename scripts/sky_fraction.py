"""Sky fraction of upward canopy photos: blue channel, one Otsu threshold rule per photo (macOS, stdlib only)."""
import struct, subprocess, tempfile, pathlib, collections

def blue(path, mask_dir=None):
    with tempfile.TemporaryDirectory() as t:
        bmp = pathlib.Path(t) / 'a.bmp'
        subprocess.run(['sips', '-s', 'format', 'bmp', str(path), '--out', str(bmp)], check=True, capture_output=True)
        d = bmp.read_bytes()
    off = struct.unpack_from('<I', d, 10)[0]
    w, h = struct.unpack_from('<ii', d, 18)
    step = struct.unpack_from('<H', d, 28)[0] // 8
    stride = (w * step + 3) & ~3
    return b''.join(d[off + y * stride: off + y * stride + w * step: step] for y in range(abs(h)))

def otsu(hist):
    total = sum(hist); s = sum(i * n for i, n in enumerate(hist))
    best = w0 = s0 = 0; t = 0
    for i in range(255):
        w0 += hist[i]; s0 += i * hist[i]
        if not w0 or w0 == total: continue
        v = w0 * (total - w0) * (s0 / w0 - (s - s0) / (total - w0)) ** 2
        if v > best: best, t = v, i
    return t  # sky is strictly above t

def frac(hist, t):
    return 100 * sum(hist[t + 1:]) / sum(hist)

def histogram(path):
    c = collections.Counter(blue(path))
    return [c[i] for i in range(256)]

assert otsu([0] * 10 + [50] + [0] * 189 + [50] + [0] * 55) in range(10, 200)
if __name__ == '__main__':
    root = pathlib.Path(__file__).resolve().parents[1] / 'data/raw/glama'
    rows = ['plot,otsu_threshold,sky_pct,sky_pct_t100,sky_pct_t140,sky_pct_t180']
    for p in ('NC', 'ND', 'SC', 'SD'):
        h = histogram(root / f'{p}_photo.jpg'); t = otsu(h)
        rows.append(f'{p},{t},' + ','.join(f'{frac(h, x):.1f}' for x in (t, 100, 140, 180)))
    print('\n'.join(rows))
    (root / 'sky_fraction.csv').write_text('\n'.join(rows) + '\n')
