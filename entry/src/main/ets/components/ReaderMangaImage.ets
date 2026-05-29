/**
 * Manga page image for the reader.
 * Super-resolution uses HarmonyOS Image high-quality decode (API 12+):
 * cubic interpolation + full-resolution decode (autoResize off).
 */
@Component
export struct ReaderMangaImage {
  @Prop url: string = '';
  @Prop readerBackground: string = '#FF000000';
  @Prop objectFit: ImageFit = ImageFit.Contain;
  @Prop superResolution: boolean = true;
  @Prop dimmed: boolean = false;

  build() {
    if (this.dimmed) {
      if (this.superResolution) {
        Image(this.url)
          .width(1)
          .height(1)
          .opacity(0)
          .objectFit(this.objectFit)
          .backgroundColor(this.readerBackground)
          .interpolation(ImageInterpolation.High)
          .autoResize(false)
      } else {
        Image(this.url)
          .width(1)
          .height(1)
          .opacity(0)
          .objectFit(this.objectFit)
          .backgroundColor(this.readerBackground)
      }
    } else if (this.superResolution) {
      Image(this.url)
        .width('100%')
        .objectFit(this.objectFit)
        .backgroundColor(this.readerBackground)
        .interpolation(ImageInterpolation.High)
        .autoResize(false)
    } else {
      Image(this.url)
        .width('100%')
        .objectFit(this.objectFit)
        .backgroundColor(this.readerBackground)
    }
  }
}
