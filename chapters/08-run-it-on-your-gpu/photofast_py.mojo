from std.os import abort
from std.python import PythonObject
from std.python.bindings import PythonModuleBuilder
from std.python.numpy import from_numpy_array

from photofast import Blur, Image


@export
def PyInit_photofast_py() abi(.c) -> PythonObject:
    try:
        var module = PythonModuleBuilder("photofast_py")
        module.def_function[blur]("blur")
        module.def_function[brighten_one]("brighten_one")
        return module.finalize()
    except e:
        abort(t"could not create photofast_py: {e}")


def blur(
    pixels: PythonObject, width: PythonObject, height: PythonObject
) raises -> PythonObject:
    """Blur a flat float32 array of red, green and blue planes in place."""
    var array = pixels
    var data = from_numpy_array[DType.float32](array)
    var image = Image(Int(py=width), Int(py=height))
    if len(data) != len(image.pixels):
        raise Error("the array does not match that width and height")
    var scratch = Image(image.width, image.height)
    for i in range(len(data)):
        image.pixels[i] = data[i]
    Blur[8](3.0).run(image, scratch)
    for i in range(len(data)):
        data[i] = image.pixels[i]
    return None


def brighten_one(
    value: PythonObject, amount: PythonObject
) raises -> PythonObject:
    """Brighten a single number: far too little work for one call."""
    return min(Float64(py=value) * Float64(py=amount), 255.0)
