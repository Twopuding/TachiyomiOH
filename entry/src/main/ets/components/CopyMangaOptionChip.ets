/** Selectable capsule for CopyManga settings ( @Prop tracks selection immediately ). */
@Component
export struct CopyMangaOptionChip {
  label: string = '';
  @Prop selected: boolean = false;
  onSelect?: () => void;

  build() {
    Button(this.label)
      .type(ButtonType.Capsule)
      .height(32)
      .fontSize(12)
      .fontColor(this.selected ? Color.White : $r('app.color.text_primary'))
      .backgroundColor(this.selected ? $r('app.color.accent') : $r('app.color.surface_variant'))
      .onClick(() => {
        this.onSelect?.();
      })
  }
}
