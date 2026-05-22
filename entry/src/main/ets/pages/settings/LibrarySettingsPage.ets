import { HdsNavigation } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { MaterialEffectHelper } from '../../common/MaterialEffectHelper';
import { AppPreferences, LibraryViewFilter } from '../../common/AppPreferences';
import { MangaRepository } from '../../repository/MangaRepository';
import { Source } from '../../model/Source';

@Entry
@Component
export struct LibrarySettingsPage {
  @State viewFilter: LibraryViewFilter = LibraryViewFilter.ALL;
  @State eligibleSources: Source[] = [];
  private repository: MangaRepository = MangaRepository.getInstance();
  private appPrefs: AppPreferences = AppPreferences.getInstance();
  private navEffect = MaterialEffectHelper.getNavigationEffect();

  aboutToAppear(): void {
    this.viewFilter = this.repository.getLibraryViewFilter();
    this.eligibleSources = this.repository.getSources().filter((s: Source) =>
      s.supportsLatest && (!this.appPrefs.hideNsfw || !s.isNsfw)
    );
  }

  private viewFilterLabel(): string {
    switch (this.viewFilter) {
      case LibraryViewFilter.UNREAD:
        return '未读';
      case LibraryViewFilter.READING:
        return '在读';
      case LibraryViewFilter.COMPLETED:
        return '已读完';
      default:
        return '全部';
    }
  }

  build() {
    HdsNavigation() {
      Scroll() {
        Column({ space: 12 }) {
          Text($r('app.string.library_settings_desc'))
            .fontSize(13)
            .fontColor($r('app.color.text_secondary'))
            .width('100%')

          Row({ space: 12 }) {
            Column({ space: 2 }) {
              Text($r('app.string.library_pref_default_view'))
                .fontSize(15)
                .fontWeight(FontWeight.Medium)
                .fontColor($r('app.color.text_primary'))
              Text($r('app.string.library_pref_default_view_desc'))
                .fontSize(12)
                .fontColor($r('app.color.text_secondary'))
            }
            .alignItems(HorizontalAlign.Start)
            .layoutWeight(1)
            Select([
              { value: '全部' },
              { value: '未读' },
              { value: '在读' },
              { value: '已读完' }
            ])
              .selected(this.viewFilter)
              .value(this.viewFilterLabel())
              .onSelect(async (index: number) => {
                const filter = index as LibraryViewFilter;
                this.viewFilter = filter;
                await this.repository.setLibraryViewFilter(filter);
              })
          }
          .width('100%')
          .padding(12)
          .backgroundColor($r('app.color.surface'))
          .borderRadius(12)

          Column({ space: 8 }) {
            Text($r('app.string.latest_pick_sources'))
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.text_primary'))
              .width('100%')
            Text($r('app.string.latest_pick_sources_hint'))
              .fontSize(12)
              .fontColor($r('app.color.text_secondary'))
              .width('100%')

            ForEach(this.eligibleSources, (source: Source) => {
              Row({ space: 8 }) {
                Text(source.name)
                  .fontSize(14)
                  .fontColor($r('app.color.text_primary'))
                  .layoutWeight(1)
                Toggle({
                  type: ToggleType.Switch,
                  isOn: this.appPrefs.isLatestSourceSelected(source.id, true)
                })
                  .selectedColor($r('app.color.accent'))
                  .onChange(async () => {
                    await this.repository.toggleLatestFeedSource(source.id);
                  })
              }
              .width('100%')
              .padding({ top: 4, bottom: 4 })
            }, (source: Source) => `lib_latest_${source.id}`)
          }
          .width('100%')
          .padding(12)
          .backgroundColor($r('app.color.surface'))
          .borderRadius(12)
        }
        .width('100%')
        .padding(16)
      }
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .titleBar(HdsNavigationHelper.createTitleBar($r('app.string.library_settings_title'), this.navEffect))
    .titleMode(HdsNavigationHelper.tabTitleMode())
  }
}
