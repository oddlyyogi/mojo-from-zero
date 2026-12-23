from std.math import ceildiv

from max.gpu import global_idx
from max.gpu.host import DeviceContext

from .denoise import DENOISE_RADIUS, trust
from .image import Image, Pixel

comptime BLOCK = 16


def denoise_kernel(
    src: ImmPointer[Pixel, ImmUntrackedOrigin],
    dst: MutPointer[Pixel, MutUntrackedOrigin],
    width32: Int32,
    height32: Int32,
):
    """Runs once for every pixel, on its own GPU thread."""
    comptime R = DENOISE_RADIUS
    var width = Int(width32)
    var height = Int(height32)
    var x = global_idx.x
    var row = global_idx.y
    if x >= width or row >= height * 3:
        return
    var y = row % height
    var plane = (row - y) * width
    var here = src.unsafe_offset(plane + y * width + x)[]
    var total: Pixel = 0
    var weights: Pixel = 0
    for dy in range(-R, R + 1):
        var yy = min(max(y + dy, 0), height - 1)
        for dx in range(-R, R + 1):
            var xx = min(max(x + dx, 0), width - 1)
            var near = src.unsafe_offset(plane + yy * width + xx)[]
            var w = trust[1](Pixel(dx * dx + dy * dy), near - here)
            total += w * near
            weights += w
    dst.unsafe_offset(plane + y * width + x)[] = total / weights


struct GpuDenoise:
    var ctx: DeviceContext[]

    def __init__(out self) raises:
        self.ctx = DeviceContext()

    def run(self, mut image: Image) raises:
        var count = len(image.pixels)
        var src = self.ctx.enqueue_create_buffer[DType.float32](count)
        var dst = self.ctx.enqueue_create_buffer[DType.float32](count)
        self.ctx.enqueue_copy(src, image.pixels)
        self.ctx.enqueue_function[denoise_kernel](
            src,
            dst,
            Int32(image.width),
            Int32(image.height),
            grid_dim=(
                ceildiv(image.width, BLOCK),
                ceildiv(image.height * 3, BLOCK),
            ),
            block_dim=(BLOCK, BLOCK),
        )
        self.ctx.enqueue_copy(image.pixels, dst)
        self.ctx.synchronize()
        # Keep both buffers alive until the GPU has finished with them.
        _ = src^
        _ = dst^
