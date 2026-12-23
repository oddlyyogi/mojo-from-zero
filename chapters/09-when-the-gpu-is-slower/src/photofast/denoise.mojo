from std.algorithm import vectorize
from std.math import exp
from std.sys import num_physical_cores

from max.algorithm import parallelize

from .filters import LANES, Filter
from .image import Image, Pixel

comptime DENOISE_RADIUS = 5
comptime SPACE = Pixel(0.08)
comptime COLOR = Pixel(0.0008)


@inline(.always)
def trust[
    lanes: Int
](distance: Pixel, change: SIMD[DType.float32, lanes]) -> SIMD[
    DType.float32, lanes
]:
    """Near pixels of a similar color count most."""
    return exp(-distance * SPACE - change * change * COLOR)


@fieldwise_init
struct Denoise(Copyable, Filter):
    """Smooth away grain but keep the edges sharp, on the CPU."""

    def name(self) -> String:
        return "denoise"

    def run(self, mut image: Image, mut scratch: Image):
        var rows = image.height * 3

        def one_row(row: Int) {mut scratch, imm}:
            var y = row % image.height
            self.row(image, scratch, y, row // image.height)

        parallelize(one_row, rows, num_physical_cores())
        swap(image, scratch)

    def row(self, image: Image, mut result: Image, y: Int, c: Int):
        comptime R = DENOISE_RADIUS
        var width = image.width
        var edge = min(R, width)
        for x in range(edge):
            result[x, y, c] = self.near_edge(image, x, y, c)
        for x in range(max(width - R, edge), width):
            result[x, y, c] = self.near_edge(image, x, y, c)

        var src = image.pixels.unsafe_ptr()
        var dst = result.pixels.unsafe_ptr().unsafe_offset(
            result.index(0, y, c)
        )

        def middle[lanes: Int](start: Int) {imm}:
            var x = start + R
            var here = src.unsafe_offset(image.index(x, y, c)).unsafe_load[
                width=lanes
            ]()
            var total = SIMD[DType.float32, lanes](0)
            var weights = SIMD[DType.float32, lanes](0)
            for dy in range(-R, R + 1):
                var yy = min(max(y + dy, 0), image.height - 1)
                for dx in range(-R, R + 1):
                    var spot = image.index(x + dx, yy, c)
                    var near = src.unsafe_offset(spot).unsafe_load[
                        width=lanes
                    ]()
                    var w = trust(Pixel(dx * dx + dy * dy), near - here)
                    total += w * near
                    weights += w
            dst.unsafe_offset(x).unsafe_store(total / weights)

        vectorize[LANES](max(width - 2 * R, 0), middle)

    def near_edge(self, image: Image, x: Int, y: Int, c: Int) -> Pixel:
        comptime R = DENOISE_RADIUS
        var here = image[x, y, c]
        var total: Pixel = 0
        var weights: Pixel = 0
        for dy in range(-R, R + 1):
            var yy = min(max(y + dy, 0), image.height - 1)
            for dx in range(-R, R + 1):
                var xx = min(max(x + dx, 0), image.width - 1)
                var near = image[xx, yy, c]
                var w = trust[1](Pixel(dx * dx + dy * dy), near - here)
                total += w * near
                weights += w
        return total / weights
