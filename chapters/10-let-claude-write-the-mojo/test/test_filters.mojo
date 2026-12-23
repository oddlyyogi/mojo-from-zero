from std.sys import has_accelerator
from std.testing import (
    TestSuite,
    assert_almost_equal,
    assert_equal,
    assert_true,
)

from photofast import Blur, Bright, Denoise, GpuDenoise, Image, Sharpen


def speckled(width: Int, height: Int) -> Image:
    var image = Image(width, height)
    for i in range(len(image.pixels)):
        image.pixels[i] = Float32(i * 37 % 256)
    return image^


def test_bright_stops_at_white() raises:
    var image = speckled(8, 8)
    var scratch = Image(8, 8)
    Bright(255).run(image, scratch)
    for value in image.pixels:
        if value != 0:
            assert_equal(value, 255)


def test_blur_leaves_a_flat_photo_alone() raises:
    # Widths around the radius check the edges and the leftover pixels.
    for width in [1, 7, 16, 17, 21, 40]:
        var image = Image(width, 9)
        for ref value in image.pixels:
            value = 80
        var scratch = Image(width, 9)
        Blur[8](3.0).run(image, scratch)
        for value in image.pixels:
            assert_almost_equal(value, 80, atol=0.001)


def test_threads_do_not_change_the_answer() raises:
    var one = speckled(61, 47)
    var many = one.copy()
    var scratch = Image(61, 47)
    Blur[8](3.0, 1).run(one, scratch)
    Blur[8](3.0, 8).run(many, scratch)
    for i in range(len(one.pixels)):
        assert_equal(one.pixels[i], many.pixels[i])


def test_sharpen_leaves_a_flat_photo_alone() raises:
    for width in [1, 7, 16, 17, 21, 40]:
        var image = Image(width, 9)
        for ref value in image.pixels:
            value = 80
        var scratch = Image(width, 9)
        Sharpen[8](1.5, 3.0).run(image, scratch)
        for value in image.pixels:
            assert_almost_equal(value, 80, atol=0.001)


def test_sharpen_follows_the_formula() raises:
    var before = speckled(61, 47)
    var blurred = before.copy()
    var sharp = before.copy()
    var scratch = Image(61, 47)
    Blur[8](3.0).run(blurred, scratch)
    Sharpen[8](0.5, 3.0).run(sharp, scratch)
    for i in range(len(before.pixels)):
        var pixel = before.pixels[i]
        var wanted = pixel + 0.5 * (pixel - blurred.pixels[i])
        wanted = min(max(wanted, 0), 255)
        assert_almost_equal(sharp.pixels[i], wanted, atol=0.001)


def test_sharpen_widens_the_step_at_an_edge() raises:
    var image = Image(40, 9)
    for c in range(3):
        for y in range(9):
            for x in range(40):
                image[x, y, c] = 100 if x < 20 else 150
    var scratch = Image(40, 9)
    Sharpen[8](1.0, 3.0).run(image, scratch)
    for c in range(3):
        assert_true(image[19, 4, c] < 99)
        assert_true(image[20, 4, c] > 151)
        assert_almost_equal(image[0, 4, c], 100, atol=0.001)
        assert_almost_equal(image[39, 4, c], 150, atol=0.001)


def test_sharpen_stays_between_black_and_white() raises:
    var image = speckled(61, 47)
    var scratch = Image(61, 47)
    Sharpen[8](50, 3.0).run(image, scratch)
    var black = 0
    var white = 0
    for value in image.pixels:
        assert_true(0 <= value <= 255)
        black += Int(value == 0)
        white += Int(value == 255)
    assert_true(black > 0 and white > 0)


def test_gpu_matches_cpu() raises:
    comptime if has_accelerator():
        var cpu = speckled(61, 47)
        var gpu = cpu.copy()
        var scratch = Image(61, 47)
        Denoise().run(cpu, scratch)
        GpuDenoise().run(gpu)
        for i in range(len(cpu.pixels)):
            assert_almost_equal(cpu.pixels[i], gpu.pixels[i], atol=0.01)


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
