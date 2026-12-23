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
    for workers in [1, 2, 3, 4, 5, 6, 7, 8, 12, 16]:
        var time = median_ms(Blur[8](3.0, workers), photo, 31)
        print(t"{workers} workers: {time} ms")
