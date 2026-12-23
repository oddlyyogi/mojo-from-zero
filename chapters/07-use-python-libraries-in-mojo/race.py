import statistics
import time

import numpy as np
from PIL import Image, ImageFilter

import photofast_py


def median_ms(work, runs=15):
    times = []
    for _ in range(runs):
        start = time.perf_counter()
        work()
        times.append((time.perf_counter() - start) * 1000)
    return statistics.median(times)


def numpy_blur(planes, radius=8, sigma=3.0):
    steps = np.arange(-radius, radius + 1)
    weights = np.exp(-(steps**2) / (2 * sigma**2))
    weights = (weights / weights.sum()).astype(np.float32)
    _, height, width = planes.shape
    wide = np.pad(planes, ((0, 0), (0, 0), (radius, radius)), "edge")
    tmp = np.zeros_like(planes)
    for i, w in enumerate(weights):
        tmp += w * wide[:, :, i : i + width]
    tall = np.pad(tmp, ((0, 0), (radius, radius), (0, 0)), "edge")
    out = np.zeros_like(planes)
    for i, w in enumerate(weights):
        out += w * tall[:, i : i + height, :]
    return out


photo = Image.open("photo.jpg").convert("RGB")
width, height = photo.size
planes = np.asarray(photo).transpose(2, 0, 1).astype(np.float32)
flat = np.ascontiguousarray(planes).reshape(-1)

ours = flat.copy()
photofast_py.blur(ours, width, height)
gap = np.abs(ours - numpy_blur(planes).reshape(-1)).max()
print(f"largest difference from NumPy: {gap:.5f}")

print(f"NumPy blur:       {median_ms(lambda: numpy_blur(planes)):7.1f} ms")
box = ImageFilter.GaussianBlur(3)
print(f"Pillow blur:      {median_ms(lambda: photo.filter(box)):7.1f} ms")
mojo_ms = median_ms(lambda: photofast_py.blur(ours, width, height))
print(f"Mojo from Python: {mojo_ms:7.1f} ms")

values = [float(v) for v in flat[:1_000_000]]
call = photofast_py.brighten_one
many = median_ms(lambda: [call(v, 1.4) for v in values], 3)
plain = median_ms(lambda: [min(v * 1.4, 255.0) for v in values], 3)
print(f"1,000,000 tiny Mojo calls: {many:.0f} ms")
print(f"the same in plain Python:  {plain:.0f} ms")
