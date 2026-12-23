from .denoise import Denoise
from .gpu import GpuDenoise
from .image import Image

# Measured with sweep.mojo: below this size the GPU has little or no lead.
comptime SMALLEST_GPU_JOB = 256 * 256


struct AutoDenoise:
    """Remove grain on whichever chip is faster for each photo."""

    var gpu: Optional[GpuDenoise]

    def __init__(out self):
        # Opening the GPU is slow, so do it once for the whole batch.
        try:
            self.gpu = GpuDenoise()
        except:
            self.gpu = None

    def run(self, mut image: Image) raises -> String:
        if self.gpu and image.width * image.height >= SMALLEST_GPU_JOB:
            self.gpu.value().run(image)
            return "GPU"
        var scratch = Image(image.width, image.height)
        Denoise().run(image, scratch)
        return "CPU"
