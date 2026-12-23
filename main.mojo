from std.sys import argv
from std.time import perf_counter_ns

from photofast import Blur, Bright, Gray, Image, apply, read_ppm, write_ppm


def main() raises:
    var args = argv()
    if len(args) != 4:
        raise Error("usage: main <gray|bright|blur> <in.ppm> <out.ppm>")
    var image = read_ppm(String(args[2]))
    var result: Image
    var start = perf_counter_ns()
    if args[1] == "gray":
        result = apply(Gray(), image)
    elif args[1] == "bright":
        result = apply(Bright(1.4), image)
    elif args[1] == "blur":
        result = apply(Blur[8](3.0), image)
    else:
        raise Error(t"unknown filter: {args[1]}")
    var spent = perf_counter_ns() - start
    write_ppm(String(args[3]), result)
    print(t"{args[1]}: {Float64(spent // 10_000) / 100} ms")
