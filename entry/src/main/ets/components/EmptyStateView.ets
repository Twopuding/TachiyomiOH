@Component
export struct EmptyStateView {
  @Prop title: ResourceStr = '';
  @Prop description: ResourceStr = '';
  @Prop symbol: Resource = $r('sys.symbol.book');

  build() {
    Column({ space: 12 }) {
      SymbolGlyph(this.symbol)
        .fontSize(48)
        .fontColor([$r('app.color.text_tertiary')])
        .opacity(0.6)

      Text(this.title)
        .fontSize(18)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))

      Text(this.description)
        .fontSize(14)
        .fontColor($r('app.color.text_secondary'))
        .textAlign(TextAlign.Center)
        .maxLines(3)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
    }
    .width('100%')
    .padding({ left: 32, right: 32 })
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
  }
}
