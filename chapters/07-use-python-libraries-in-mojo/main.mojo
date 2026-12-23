from std.sys import argv
from std.time import perf_counter_ns

from photofast import Blur, Bright, Filter, Gray, Image
from photofast import load_photo, save_photo


def show[F: Filter](
    filter: F, var image: Image, mut scratch: Image, path: String
) raises:
    var start = perf_counter_ns()
    filter.run(image, scratch)
    var spent = perf_counter_ns() - start
    print(t"{filter.name()}: {Float64(spent // 10_000) / 100} ms")
    save_photo(path, image)


def main() raises:
    var args = argv()
    if len(args) != 4:
        raise Error("usage: main <gray|bright|blur> <in photo> <out photo>")
    var image = load_photo(String(args[2]))
    var scratch = Image(image.width, image.height)
    var path = String(args[3])
    if args[1] == "gray":
        show(Gray(), image^, scratch, path)
    elif args[1] == "bright":
        show(Bright(1.4), image^, scratch, path)
    elif args[1] == "blur":
        show(Blur[8](3.0), image^, scratch, path)
    else:
        raise Error(t"unknown filter: {args[1]}")
