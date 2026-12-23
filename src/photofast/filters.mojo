from std.algorithm import vectorize
from std.math import exp
from std.sys import simd_width_of

from .image import Image, Pixel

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

    def __init__(out self, sigma: Float64):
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
        for c in range(3):
            for y in range(image.height):
                self.across(image, scratch, y, c)
            for y in range(image.height):
                self.down(scratch, image, y, c)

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
