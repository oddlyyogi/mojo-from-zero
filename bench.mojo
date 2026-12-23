from std.time import perf_counter_ns

from photofast import Blur, Filter, Image, read_ppm


def median_ms[F: Filter](filter: F, photo: Image, runs: Int) -> Float64:
    var image = photo.copy()
    var scratch = Image(photo.width, photo.height)
    var times = List[Int]()
    for _ in range(runs):
        var start = perf_counter_ns()
        filter.run(image, scratch)
        times.append(perf_counter_ns() - start)
    sort(times)
    return Float64(times[runs // 2] // 10_000) / 100


def main() raises:
    var photo = read_ppm("photo.ppm")
    print(t"blur: {median_ms(Blur[8](3.0), photo, 15)} ms (median of 15)")
