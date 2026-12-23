from std.algorithm import vectorize
from std.math import exp
from std.sys import num_physical_cores, simd_width_of

from max.algorithm import parallelize

from .image import Image, Pixel

comptime BAND = 16
comptime LANES = simd_width_of[Pixel]()


trait Filter:
    """Anything that can change a photo in place."""

    def name(self) -> String:
        ...

    def run(self, mut image: Image, mut scratch: Image):
        ...


@fieldwise_init
struct Gray(Copyable, Filter):
    def name(self) -> String:
        return "gray"

    def run(self, mut image: Image, mut scratch: Image):
        for y in range(image.height):
            for x in range(image.width):
                var light = (
                    0.299 * image[x, y, 0]
                    + 0.587 * image[x, y, 1]
                    + 0.114 * image[x, y, 2]
                )
                for c in range(3):
                    image[x, y, c] = light


@fieldwise_init
struct Bright(Copyable, Filter):
    var amount: Pixel

    def name(self) -> String:
        return "bright"

    def run(self, mut image: Image, mut scratch: Image):
        for ref pixel in image.pixels:
            pixel = min(max(pixel * self.amount, 0), 255)


struct Blur[radius: Int](Copyable, Filter):
    comptime count = 2 * Self.radius + 1
    var weights: Array[Pixel, Self.count]
    var workers: Int

    def __init__(out self, sigma: Float64, workers: Int = 0):
        self.workers = workers if workers > 0 else num_physical_cores()
        self.weights = Array[Pixel, Self.count](fill=0)
        var raw = List[Float64]()
        var total = 0.0
        for i in range(-Self.radius, Self.radius + 1):
            var w = exp(-Float64(i * i) / (2 * sigma * sigma))
            raw.append(w)
            total += w
        for i in range(Self.count):
            self.weights[i] = Pixel(raw[i] / total)

    def name(self) -> String:
        return "blur"

    def run(self, mut image: Image, mut scratch: Image):
        var height = image.height
        var bands = (3 * height + BAND - 1) // BAND

        def across_band(band: Int) {mut scratch, imm}:
            var last = min((band + 1) * BAND, 3 * height)
            for row in range(band * BAND, last):
                self.across(image, scratch, row % height, row // height)

        def down_band(band: Int) {mut image, imm}:
            var last = min((band + 1) * BAND, 3 * height)
            for row in range(band * BAND, last):
                self.down(scratch, image, row % height, row // height)

        parallelize(across_band, bands, self.workers)
        parallelize(down_band, bands, self.workers)

    def across(self, image: Image, mut result: Image, y: Int, c: Int):
        """Blur one row left to right, several pixels at a time."""
        var width = image.width
        var edge = min(Self.radius, width)
        for x in range(edge):
            result[x, y, c] = self.near_edge(image, x, y, c)
        for x in range(max(width - Self.radius, edge), width):
            result[x, y, c] = self.near_edge(image, x, y, c)

        var start = image.index(0, y, c)
        var src = image.pixels.unsafe_ptr().unsafe_offset(start)
        var dst = result.pixels.unsafe_ptr().unsafe_offset(start)

        def middle[lanes: Int](x: Int) {imm}:
            var total = SIMD[DType.float32, lanes](0)
            for i in range(Self.count):
                var group = src.unsafe_offset(x + i).unsafe_load[
                    width=lanes
                ]()
                total += group * self.weights[i]
            dst.unsafe_offset(x + Self.radius).unsafe_store(total)

        vectorize[LANES](max(width - 2 * Self.radius, 0), middle)

    def down(self, image: Image, mut result: Image, y: Int, c: Int):
        """Blur one row top to bottom, several pixels at a time."""
        var src = image.pixels.unsafe_ptr()
        var dst = result.pixels.unsafe_ptr().unsafe_offset(
            image.index(0, y, c)
        )

        def column[lanes: Int](x: Int) {imm}:
            var total = SIMD[DType.float32, lanes](0)
            for i in range(Self.count):
                var yy = min(max(y + i - Self.radius, 0), image.height - 1)
                var spot = image.index(x, yy, c)
                var group = src.unsafe_offset(spot).unsafe_load[
                    width=lanes
                ]()
                total += group * self.weights[i]
            dst.unsafe_offset(x).unsafe_store(total)

        vectorize[LANES](image.width, column)

    def near_edge(self, image: Image, x: Int, y: Int, c: Int) -> Pixel:
        var total: Pixel = 0
        for i in range(Self.count):
            var xx = min(max(x + i - Self.radius, 0), image.width - 1)
            total += image[xx, y, c] * self.weights[i]
        return total


struct Sharpen[radius: Int](Copyable, Filter):
    """Push every pixel away from its blurred neighborhood."""

    var amount: Pixel
    var blur: Blur[Self.radius]

    def __init__(out self, amount: Pixel, sigma: Float64, workers: Int = 0):
        self.amount = amount
        self.blur = Blur[Self.radius](sigma, workers)

    def name(self) -> String:
        return "sharpen"

    def run(self, mut image: Image, mut scratch: Image):
        # Blur needs scratch for itself, so blur a copy of the photo.
        var soft = image.copy()
        self.blur.run(soft, scratch)

        var src = soft.pixels.unsafe_ptr()
        var dst = image.pixels.unsafe_ptr()

        def push[lanes: Int](i: Int) {imm}:
            var pixel = dst.unsafe_offset(i).unsafe_load[width=lanes]()
            var blurred = src.unsafe_offset(i).unsafe_load[width=lanes]()
            var sharp = pixel + (pixel - blurred) * self.amount
            dst.unsafe_offset(i).unsafe_store(min(max(sharp, 0), 255))

        vectorize[LANES](len(image.pixels), push)
