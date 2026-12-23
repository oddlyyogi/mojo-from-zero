from std.testing import TestSuite, assert_equal, assert_raises

from photofast import Image, read_ppm, write_ppm


def test_pixels_stay_where_you_put_them() raises:
    var image = Image(4, 3)
    image[2, 1, 0] = 50
    image[2, 1, 2] = 90
    assert_equal(image[2, 1, 0], 50)
    assert_equal(image[2, 1, 1], 0)
    assert_equal(image[2, 1, 2], 90)


def test_a_saved_photo_loads_back() raises:
    var image = Image(2, 2)
    image[1, 0, 1] = 200
    write_ppm("test_photo.ppm", image)
    var loaded = read_ppm("test_photo.ppm")
    assert_equal(loaded.width, 2)
    assert_equal(loaded[1, 0, 1], 200)


def test_a_bad_file_is_refused() raises:
    with open("test_bad.ppm", "w") as f:
        f.write("this is not a photo at all")
    with assert_raises(contains="not a PPM photo"):
        _ = read_ppm("test_bad.ppm")


def main() raises:
    TestSuite.discover_tests[__functions_in_module()]().run()
