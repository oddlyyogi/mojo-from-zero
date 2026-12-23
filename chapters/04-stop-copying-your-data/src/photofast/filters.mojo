from std.math import exp

from .image import Image, Pixel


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
                for x in range(image.width):
                    scratch[x, y, c] = self.across(image, x, y, c)
            for y in range(image.height):
                for x in range(image.width):
                    image[x, y, c] = self.down(scratch, x, y, c)

    def across(self, image: Image, x: Int, y: Int, c: Int) -> Pixel:
        var total: Pixel = 0
        for i in range(-Self.radius, Self.radius + 1):
            var xx = min(max(x + i, 0), image.width - 1)
            total += image[xx, y, c] * self.weights[i + Self.radius]
        return total

    def down(self, image: Image, x: Int, y: Int, c: Int) -> Pixel:
        var total: Pixel = 0
        for i in range(-Self.radius, Self.radius + 1):
            var yy = min(max(y + i, 0), image.height - 1)
            total += image[x, yy, c] * self.weights[i + Self.radius]
        return total
