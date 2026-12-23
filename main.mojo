from std.sys import argv
from std.time import perf_counter_ns

from photofast import AutoDenoise, load_photo, save_photo


def main() raises:
    var args = argv()
    if len(args) < 2:
        raise Error("usage: main <photo> [more photos]")
    var denoise = AutoDenoise()
    for i in range(1, len(args)):
        var image = load_photo(String(args[i]))
        var start = perf_counter_ns()
        var chip = denoise.run(image)
        var spent = perf_counter_ns() - start
        print(t"{image}: {Float64(spent // 10_000) / 100} ms on the {chip}")
        save_photo(String(t"clean_{i}.png"), image)
