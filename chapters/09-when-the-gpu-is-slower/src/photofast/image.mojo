comptime Pixel = Float32


struct Image(Copyable, Writable):
    """A color photo: all red values, then all green, then all blue."""

    var width: Int
    var height: Int
    var pixels: List[Pixel]

    def __init__(out self, width: Int, height: Int):
        self.width = width
        self.height = height
        self.pixels = List[Pixel](length=width * height * 3, fill=0)

    def index(self, x: Int, y: Int, c: Int) -> Int:
        return (c * self.height + y) * self.width + x

    def __getitem__(self, x: Int, y: Int, c: Int) -> Pixel:
        return self.pixels[self.index(x, y, c)]

    def __setitem__(mut self, x: Int, y: Int, c: Int, value: Pixel):
        self.pixels[self.index(x, y, c)] = value

    def write_to(self, mut writer: Some[Writer]):
        writer.write(t"Image {self.width} x {self.height}")


def read_ppm(path: String) raises -> Image:
    var file: List[UInt8]
    with open(path, "r") as f:
        file = f.read_bytes()
    var words = List[String]()
    var word = String()
    var pos = 0
    while len(words) < 4:
        if pos == len(file):
            raise Error(t"{path} is not a PPM photo")
        var byte = file[pos]
        if byte == 32 or byte == 10:
            words.append(word)
            word = String()
        else:
            word += chr(Int(byte))
        pos += 1
    if words[0] != "P6":
        raise Error(t"{path} is not a PPM photo")
    var image = Image(Int(words[1]), Int(words[2]))
    var size = image.width * image.height
    if len(file) - pos != size * 3:
        raise Error(t"{path} is cut short")
    for i in range(size):
        for c in range(3):
            image.pixels[c * size + i] = Pixel(file[pos + i * 3 + c])
    return image^


def to_byte(value: Pixel) -> UInt8:
    return UInt8(min(max(value + 0.5, 0), 255))


def write_ppm(path: String, image: Image) raises:
    var size = image.width * image.height
    var data = List[UInt8](length=size * 3, fill=0)
    for i in range(size):
        for c in range(3):
            data[i * 3 + c] = to_byte(image.pixels[c * size + i])
    with open(path, "w") as f:
        f.write(t"P6\n{image.width} {image.height}\n255\n")
        f.write_bytes(data)
