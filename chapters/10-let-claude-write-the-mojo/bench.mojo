from std.time import perf_counter_ns

from photofast import Denoise, GpuDenoise, Image, load_photo, save_photo


def main() raises:
    var photo = load_photo("photo.jpg")
    var scratch = Image(photo.width, photo.height)
    var gpu = GpuDenoise()

    var cpu_times = List[Int]()
    var gpu_times = List[Int]()
    var from_cpu = photo.copy()
    var from_gpu = photo.copy()
    for _ in range(9):
        from_cpu = photo.copy()
        var start = perf_counter_ns()
        Denoise().run(from_cpu, scratch)
        cpu_times.append(perf_counter_ns() - start)

        from_gpu = photo.copy()
        start = perf_counter_ns()
        gpu.run(from_gpu)
        gpu_times.append(perf_counter_ns() - start)
    var first = gpu_times[0]
    sort(cpu_times)
    sort(gpu_times)

    var gap: Float32 = 0
    for i in range(len(photo.pixels)):
        gap = max(gap, abs(from_cpu.pixels[i] - from_gpu.pixels[i]))
    print("largest difference:", gap)
    print(t"CPU, 8 cores: {Float64(cpu_times[4] // 10_000) / 100} ms")
    print(t"GPU:          {Float64(gpu_times[4] // 10_000) / 100} ms")
    print(t"first GPU run: {Float64(first // 10_000) / 100} ms")
    save_photo("denoise.png", from_gpu)
