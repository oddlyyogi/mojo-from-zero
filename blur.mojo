from std.math import exp
from std.sys import argv
from std.time import perf_counter_ns


def make_weights(radius: Int, sigma: Float64) -> List[Float64]:
    var weights = List[Float64]()
    var total = 0.0
    for i in range(-radius, radius + 1):
        var w = exp(-Float64(i * i) / (2 * sigma * sigma))
        weights.append(w)
        total += w
    for i in range(len(weights)):
        weights[i] /= total
    return weights^


def blur(
    src: List[Float64], width: Int, height: Int, weights: List[Float64]
) -> List[Float64]:
    var radius = len(weights) // 2
    var tmp = List[Float64](length=width * height, fill=0)
    var result = List[Float64](length=width * height, fill=0)
    for y in range(height):
        for x in range(width):
            var total = 0.0
            for i in range(-radius, radius + 1):
                var xx = min(max(x + i, 0), width - 1)
                total += src[y * width + xx] * weights[i + radius]
            tmp[y * width + x] = total
    for y in range(height):
        for x in range(width):
            var total = 0.0
            for i in range(-radius, radius + 1):
                var yy = min(max(y + i, 0), height - 1)
                total += tmp[yy * width + x] * weights[i + radius]
            result[y * width + x] = total
    return result^


def main() raises:
    var args = argv()
    var width = Int(args[1])
    var height = Int(args[2])
    var header = String(t"P6\n{width} {height}\n255\n")
    var file: List[UInt8]
    with open("photo.ppm", "r") as f:
        file = f.read_bytes()
    var skip = header.byte_length()

    var output = List[UInt8](length=width * height * 3, fill=0)
    var weights = make_weights(8, 3.0)
    var spent = 0
    for c in range(3):
        var plane = List[Float64](length=width * height, fill=0)
        for i in range(width * height):
            plane[i] = Float64(file[skip + i * 3 + c])
        var start = perf_counter_ns()
        var blurred = blur(plane, width, height, weights)
        spent += perf_counter_ns() - start
        for i in range(width * height):
            output[i * 3 + c] = UInt8(blurred[i] + 0.5)

    with open("blur_mojo.ppm", "w") as f:
        f.write(header)
        f.write_bytes(output)
    print("Mojo blur:", spent // 1_000_000, "ms")
