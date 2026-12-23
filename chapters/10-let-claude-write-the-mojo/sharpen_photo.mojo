from photofast import AutoDenoise, Image, Sharpen, load_photo, save_photo


def main() raises:
    var image = load_photo("photo.jpg")
    var scratch = Image(image.width, image.height)
    _ = AutoDenoise().run(image)
    Sharpen[8](0.5, 3.0).run(image, scratch)
    save_photo("sharp.png", image)
    print("saved sharp.png")
