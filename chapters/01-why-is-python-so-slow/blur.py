import math
import time


def read_ppm(path):
    with open(path, "rb") as f:
        f.readline()
        width, height = map(int, f.readline().split())
        f.readline()
        data = f.read()
    planes = [[float(v) for v in data[c::3]] for c in range(3)]
    return width, height, planes


def write_ppm(path, width, height, planes):
    data = bytearray(width * height * 3)
    for c in range(3):
        data[c::3] = bytes(int(v + 0.5) for v in planes[c])
    with open(path, "wb") as f:
        f.write(f"P6\n{width} {height}\n255\n".encode())
        f.write(data)


def make_weights(radius, sigma):
    weights = []
    for i in range(-radius, radius + 1):
        weights.append(math.exp(-(i * i) / (2 * sigma * sigma)))
    total = sum(weights)
    return [w / total for w in weights]


def blur(src, width, height, weights):
    radius = len(weights) // 2
    tmp = [0.0] * (width * height)
    out = [0.0] * (width * height)
    for y in range(height):
        for x in range(width):
            total = 0.0
            for i in range(-radius, radius + 1):
                xx = min(max(x + i, 0), width - 1)
                total += src[y * width + xx] * weights[i + radius]
            tmp[y * width + x] = total
    for y in range(height):
        for x in range(width):
            total = 0.0
            for i in range(-radius, radius + 1):
                yy = min(max(y + i, 0), height - 1)
                total += tmp[yy * width + x] * weights[i + radius]
            out[y * width + x] = total
    return out


width, height, planes = read_ppm("photo.ppm")
weights = make_weights(8, 3.0)
start = time.perf_counter()
planes = [blur(p, width, height, weights) for p in planes]
elapsed = (time.perf_counter() - start) * 1000
write_ppm("blur_python.ppm", width, height, planes)
print(f"Python blur: {elapsed:.0f} ms")
