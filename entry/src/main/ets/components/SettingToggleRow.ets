/**
 * Reusable toggle row for settings screens (Phase 8).
 */
@Component
export struct SettingToggleRow {
  title: ResourceStr = '';
  subtitle: ResourceStr = '';
  @Prop showSubtitle: boolean = false;
  @Prop isOn: boolean = false;
  onChanged?: (value: boolean) => void;

  build() {
    Row({ space: 12 }) {
      Column({ space: 2 }) {
        Text(this.title)
          .fontSize(15)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_primary'))
        if (this.showSubtitle) {
          Text(this.subtitle)
            .fontSize(12)
            .fontColor($r('app.color.text_secondary'))
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Toggle({ type: ToggleType.Switch, isOn: this.isOn })
        .selectedColor($r('app.color.accent'))
        .onChange((value: boolean) => {
          this.onChanged?.(value);
        })
    }
    .width('100%')
    .padding(12)
    .backgroundColor($r('app.color.surface'))
    .borderRadius(12)
  }
}
