from std.time import perf_counter_ns

from photofast import Blur, Denoise, Filter, GpuBlur, GpuDenoise, Image


def pattern(width: Int, height: Int) -> Image:
    var image = Image(width, height)
    for i in range(len(image.pixels)):
        image.pixels[i] = Float32(i * 7 % 256)
    return image^


def middle(var times: List[Int]) -> Float64:
    sort(times)
    return Float64(times[len(times) // 2] // 1000) / 1000


def time_cpu[F: Filter](filter: F, image: Image, runs: Int) -> Float64:
    var work = image.copy()
    var scratch = Image(image.width, image.height)
    var times = List[Int]()
    for _ in range(runs):
        var start = perf_counter_ns()
        filter.run(work, scratch)
        times.append(perf_counter_ns() - start)
    return middle(times^)


def main() raises:
    var denoise = GpuDenoise()
    var blur = GpuBlur()
    print("job,size,cpu_ms,gpu_ms")
    for size in [64, 128, 256, 384, 512, 1024, 2048]:
        var image = pattern(size, size)
        var runs = 5 if size > 1500 else 15
        var cpu = time_cpu(Denoise(), image, runs)
        var work = image.copy()
        var times = List[Int]()
        for _ in range(runs):
            var start = perf_counter_ns()
            denoise.run(work)
            times.append(perf_counter_ns() - start)
        print(t"denoise,{size},{cpu},{middle(times^)}")

    var photo = pattern(2048, 2048)
    comptime for radius in [2, 4, 8, 16, 32, 64]:
        var filter = Blur[radius](Float64(radius) / 2.7)
        var cpu = time_cpu(filter, photo, 7)
        var work = photo.copy()
        var times = List[Int]()
        for _ in range(7):
            var start = perf_counter_ns()
            blur.run(filter, work)
            times.append(perf_counter_ns() - start)
        print(t"blur,{radius},{cpu},{middle(times^)}")
