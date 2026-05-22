import { Manga } from '../model/Manga';

@Component
export struct MangaCoverCard {
  @Prop manga: Manga = new Manga();
  @Prop showContinue: boolean = false;
  /** 0–100; values below 0 hide the progress bar. */
  @Prop progressPercent: number = -1;
  onItemClick?: (manga: Manga) => void;
  onContinueClick?: (manga: Manga) => void;

  build() {
    Column({ space: 6 }) {
      Stack({ alignContent: Alignment.TopEnd }) {
        Column() {
          if (this.manga.coverUrl.length > 0) {
            Image(this.manga.coverUrl)
              .width('100%')
              .height('100%')
              .objectFit(ImageFit.Cover)
              .borderRadius(8)
          } else {
            Column() {
              SymbolGlyph($r('sys.symbol.text_book_closed'))
                .fontSize(28)
                .fontColor([$r('app.color.text_tertiary')])
            }
            .width('100%')
            .height('100%')
            .justifyContent(FlexAlign.Center)
            .alignItems(HorizontalAlign.Center)
            .backgroundColor($r('app.color.surface_variant'))
            .borderRadius(8)
          }
        }
        .width('100%')
        .aspectRatio(0.7)
        .clip(true)

        if (this.manga.unreadCount > 0) {
          Text(`${this.manga.unreadCount}`)
            .fontSize(11)
            .fontColor(Color.White)
            .fontWeight(FontWeight.Bold)
            .padding({ left: 6, right: 6, top: 2, bottom: 2 })
            .backgroundColor($r('app.color.accent'))
            .borderRadius(10)
            .margin({ top: 6, right: 6 })
        }
      }

      Text(this.manga.title)
        .fontSize(13)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')

      if (this.manga.lastReadChapter.length > 0) {
        Text(this.manga.lastReadChapter)
          .fontSize(11)
          .fontColor($r('app.color.text_secondary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
      }

      if (this.progressPercent >= 0 && this.progressPercent < 100) {
        Progress({ value: this.progressPercent, total: 100, type: ProgressType.Linear })
          .width('100%')
          .height(4)
          .color($r('app.color.accent'))
          .backgroundColor($r('app.color.surface_variant'))
      }

      if (this.showContinue && this.manga.lastReadChapter.length > 0) {
        Button($r('app.string.library_continue_read'))
          .type(ButtonType.Capsule)
          .width('100%')
          .height(28)
          .fontSize(11)
          .backgroundColor($r('app.color.accent'))
          .fontColor(Color.White)
          .onClick(() => {
            this.onContinueClick?.(this.manga);
          })
      }
    }
    .width('100%')
    .onClick(() => {
      this.onItemClick?.(this.manga);
    })
  }
}
