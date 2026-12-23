from std.math import exp
from std.sys import argv
from std.time import perf_counter_ns

comptime Pixel = Float32
comptime RADIUS = 8


enum Filter:
    case gray
    case bright
    case blur


def parse_filter(name: String) raises -> Filter:
    if name == "gray":
        return .gray
    if name == "bright":
        return .bright
    if name == "blur":
        return .blur
    raise Error(t"unknown filter: {name}")


def read_ppm(path: String) raises -> Tuple[Int, Int, List[Pixel]]:
    var file: List[UInt8]
    with open(path, "r") as f:
        file = f.read_bytes()
    # A header has four numbers in it: P6, width, height, 255.
    var words = List[String]()
    var word = String()
    var pos = 0
    while len(words) < 4:
        if pos == len(file):
            raise Error(t"{path} is not a PPM photo")
        var byte = file[pos]
        if byte == 32 or byte == 10:
            words.append(word)
            word = String()
        else:
            word += chr(Int(byte))
        pos += 1
    if words[0] != "P6":
        raise Error(t"{path} is not a PPM photo")
    var width = Int(words[1])
    var height = Int(words[2])
    if len(file) - pos != width * height * 3:
        raise Error(t"{path} is cut short")
    var pixels = List[Pixel](length=width * height * 3, fill=0)
    for i in range(width * height):
        for c in range(3):
            pixels[c * width * height + i] = Pixel(file[pos + i * 3 + c])
    return (width, height, pixels^)


def to_byte(value: Pixel) -> UInt8:
    return UInt8(min(max(value + 0.5, 0), 255))


def write_ppm(
    path: String, width: Int, height: Int, pixels: List[Pixel]
) raises:
    var data = List[UInt8](length=width * height * 3, fill=0)
    for i in range(width * height):
        for c in range(3):
            data[i * 3 + c] = to_byte(pixels[c * width * height + i])
    with open(path, "w") as f:
        f.write(t"P6\n{width} {height}\n255\n")
        f.write_bytes(data)


def make_weights(sigma: Float64) -> Array[Pixel, 2 * RADIUS + 1]:
    var raw = List[Float64]()
    var total = 0.0
    for i in range(-RADIUS, RADIUS + 1):
        raw.append(exp(-Float64(i * i) / (2 * sigma * sigma)))
        total += raw[i + RADIUS]
    var weights = Array[Pixel, 2 * RADIUS + 1](fill=0)
    for i in range(len(raw)):
        weights[i] = Pixel(raw[i] / total)
    return weights^


def gray(pixels: List[Pixel], width: Int, height: Int) -> List[Pixel]:
    var size = width * height
    var result = List[Pixel](length=size * 3, fill=0)
    for i in range(size):
        var light = (
            0.299 * pixels[i]
            + 0.587 * pixels[size + i]
            + 0.114 * pixels[2 * size + i]
        )
        for c in range(3):
            result[c * size + i] = light
    return result^


def bright(pixels: List[Pixel], amount: Pixel) -> List[Pixel]:
    var result = List[Pixel](length=len(pixels), fill=0)
    for i in range(len(pixels)):
        result[i] = min(max(pixels[i] * amount, 0), 255)
    return result^


def blur(pixels: List[Pixel], width: Int, height: Int) -> List[Pixel]:
    var weights = make_weights(3.0)
    var tmp = List[Pixel](length=len(pixels), fill=0)
    var result = List[Pixel](length=len(pixels), fill=0)
    for c in range(3):
        var start = c * width * height
        for y in range(height):
            for x in range(width):
                var total: Pixel = 0
                for i in range(-RADIUS, RADIUS + 1):
                    var xx = min(max(x + i, 0), width - 1)
                    var near = pixels[start + y * width + xx]
                    total += near * weights[i + RADIUS]
                tmp[start + y * width + x] = total
        for y in range(height):
            for x in range(width):
                var total: Pixel = 0
                for i in range(-RADIUS, RADIUS + 1):
                    var yy = min(max(y + i, 0), height - 1)
                    var near = tmp[start + yy * width + x]
                    total += near * weights[i + RADIUS]
                result[start + y * width + x] = total
    return result^


def main() raises:
    var args = argv()
    if len(args) != 4:
        raise Error("usage: photofast <gray|bright|blur> <in> <out>")
    var choice = parse_filter(String(args[1]))
    var photo = read_ppm(String(args[2]))
    ref pixels = photo[2]
    var result: List[Pixel]
    var start = perf_counter_ns()
    match choice:
        case .gray:
            result = gray(pixels, photo[0], photo[1])
        case .bright:
            result = bright(pixels, 1.4)
        case .blur:
            result = blur(pixels, photo[0], photo[1])
    var spent = perf_counter_ns() - start
    write_ppm(String(args[3]), photo[0], photo[1], result)
    print(t"{args[1]}: {Float64(spent // 10_000) / 100} ms")
