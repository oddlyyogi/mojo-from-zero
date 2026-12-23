from std.python import Python, PythonObject
from std.python.numpy import copy_to_numpy_array, from_numpy_array

from .image import Image, Pixel, to_byte


def load_photo(path: String) raises -> Image:
    """Open any photo Pillow can read, such as JPEG or PNG."""
    var pillow = Python.import_module("PIL.Image")
    var np = Python.import_module("numpy")
    var photo = pillow.open(path).convert("RGB")
    var image = Image(Int(py=photo.width), Int(py=photo.height))
    var array = np.array(photo).reshape(-1)
    var bytes = from_numpy_array[DType.uint8](array)
    var size = image.width * image.height
    for i in range(size):
        for c in range(3):
            image.pixels[c * size + i] = Pixel(bytes[i * 3 + c])
    return image^


def save_photo(path: String, image: Image) raises:
    var pillow = Python.import_module("PIL.Image")
    var size = image.width * image.height
    var data = List[UInt8](length=size * 3, fill=0)
    for i in range(size):
        for c in range(3):
            data[i * 3 + c] = to_byte(image.pixels[c * size + i])
    var array = copy_to_numpy_array(data)
    var rows = array.reshape(image.height, image.width, 3)
    pillow.fromarray(rows).save(path)
