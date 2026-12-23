from std.math import ceildiv

from max.gpu import global_idx
from max.gpu.host import DeviceContext

from .filters import Blur
from .image import Image, Pixel

comptime BLOCK = 16


def blur_kernel(
    src: ImmPointer[Pixel, ImmUntrackedOrigin],
    dst: MutPointer[Pixel, MutUntrackedOrigin],
    weights: ImmPointer[Pixel, ImmUntrackedOrigin],
    width32: Int32,
    height32: Int32,
    radius32: Int32,
    down: Int32,
):
    var width = Int(width32)
    var height = Int(height32)
    var radius = Int(radius32)
    var x = global_idx.x
    var row = global_idx.y
    if x >= width or row >= height * 3:
        return
    var y = row % height
    var plane = (row - y) * width
    var total: Pixel = 0
    for i in range(2 * radius + 1):
        var step = i - radius
        var xx = x
        var yy = y
        if down == 1:
            yy = min(max(y + step, 0), height - 1)
        else:
            xx = min(max(x + step, 0), width - 1)
        var near = src.unsafe_offset(plane + yy * width + xx)[]
        total += near * weights.unsafe_offset(i)[]
    dst.unsafe_offset(plane + y * width + x)[] = total


struct GpuBlur:
    var ctx: DeviceContext[]

    def __init__(out self) raises:
        self.ctx = DeviceContext()

    def run[radius: Int](self, blur: Blur[radius], mut image: Image) raises:
        var count = len(image.pixels)
        var weights = List[Pixel]()
        for i in range(blur.count):
            weights.append(blur.weights[i])
        var a = self.ctx.enqueue_create_buffer[DType.float32](count)
        var b = self.ctx.enqueue_create_buffer[DType.float32](count)
        var w = self.ctx.enqueue_create_buffer[DType.float32](len(weights))
        self.ctx.enqueue_copy(a, image.pixels)
        self.ctx.enqueue_copy(w, weights)
        var grid = (
            ceildiv(image.width, BLOCK),
            ceildiv(image.height * 3, BLOCK),
        )
        var size = (Int32(image.width), Int32(image.height), Int32(radius))
        self.ctx.enqueue_function[blur_kernel](
            a, b, w, size[0], size[1], size[2], Int32(0),
            grid_dim=grid, block_dim=(BLOCK, BLOCK),
        )
        self.ctx.enqueue_function[blur_kernel](
            b, a, w, size[0], size[1], size[2], Int32(1),
            grid_dim=grid, block_dim=(BLOCK, BLOCK),
        )
        self.ctx.enqueue_copy(image.pixels, a)
        self.ctx.synchronize()
        # Keep these alive until the GPU has finished with them.
        _ = a^
        _ = b^
        _ = w^
        _ = weights^
