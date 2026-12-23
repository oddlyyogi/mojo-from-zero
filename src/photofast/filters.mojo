from std.math import exp

from .image import Image, Pixel


trait Filter:
    """Anything that can turn one photo into another."""

    def name(self) -> String:
        ...

    def run(self, image: Image) -> Image:
        ...


@fieldwise_init
struct Gray(Copyable, Filter):
    def name(self) -> String:
        return "gray"

    def run(self, image: Image) -> Image:
        var result = Image(image.width, image.height)
        for y in range(image.height):
            for x in range(image.width):
                var light = (
                    0.299 * image[x, y, 0]
                    + 0.587 * image[x, y, 1]
                    + 0.114 * image[x, y, 2]
                )
                for c in range(3):
                    result[x, y, c] = light
        return result^


@fieldwise_init
struct Bright(Copyable, Filter):
    var amount: Pixel

    def name(self) -> String:
        return "bright"

    def run(self, image: Image) -> Image:
        var result = Image(image.width, image.height)
        for i in range(len(image.pixels)):
            var value = image.pixels[i] * self.amount
            result.pixels[i] = min(max(value, 0), 255)
        return result^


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

    def run(self, image: Image) -> Image:
        var tmp = Image(image.width, image.height)
        var result = Image(image.width, image.height)
        for c in range(3):
            for y in range(image.height):
                for x in range(image.width):
                    var total: Pixel = 0
                    for i in range(-Self.radius, Self.radius + 1):
                        var xx = min(max(x + i, 0), image.width - 1)
                        total += image[xx, y, c] * self.weights[
                            i + Self.radius
                        ]
                    tmp[x, y, c] = total
            for y in range(image.height):
                for x in range(image.width):
                    var total: Pixel = 0
                    for i in range(-Self.radius, Self.radius + 1):
                        var yy = min(max(y + i, 0), image.height - 1)
                        total += tmp[x, yy, c] * self.weights[
                            i + Self.radius
                        ]
                    result[x, y, c] = total
        return result^


def apply[F: Filter](filter: F, image: Image) -> Image:
    print(t"running {filter.name()} on {image}")
    return filter.run(image)
