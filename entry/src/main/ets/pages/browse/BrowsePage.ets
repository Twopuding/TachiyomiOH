import router from '@ohos.router';
import { HdsNavigation } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { MaterialEffectHelper } from '../../common/MaterialEffectHelper';
import { MangaRepository } from '../../repository/MangaRepository';
import { Source, SourceCategory } from '../../model/Source';
import { ExtensionCatalog } from '../../source/ExtensionCatalog';
import { EmptyStateView } from '../../components/EmptyStateView';
import { PageContentInsets } from '../../common/PageContentInsets';
import { SafeAreaInsets } from '../../common/SafeAreaInsets';

@Component
export struct BrowsePage {
  @State sources: Source[] = [];
  @State categoryFilter: number = 0;
  @State showManagePanel: boolean = false;
  private repository: MangaRepository = MangaRepository.getInstance();
  private navEffect = MaterialEffectHelper.getNavigationEffect();
  private listScroller: Scroller = new Scroller();
  @StorageLink(SafeAreaInsets.NAVIGATION_BAR_HEIGHT_VP) navigationBarHeightVp: number = 0;

  aboutToAppear(): void {
    this.reloadSources();
  }

  private async reloadSources(): Promise<void> {
    const category = this.getActiveCategory();
    this.sources = await this.repository.getSourcesForBrowse(category);
  }

  private getActiveCategory(): SourceCategory | 'all' {
    if (this.categoryFilter === 1) {
      return 'chinese';
    }
    if (this.categoryFilter === 2) {
      return 'multilang';
    }
    return 'all';
  }

  private openSource(source: Source): void {
    if (!source.isEnabled) {
      return;
    }
    const unavailable = this.repository.getSourceUnavailableMessage(source.id);
    if (unavailable !== null) {
      return;
    }
    router.pushUrl({
      url: 'pages/browse/SourceBrowsePage',
      params: { sourceId: source.id, sourceName: source.name }
    });
  }

  private async toggleEnabled(source: Source, enabled: boolean): Promise<void> {
    await this.repository.setSourceEnabled(source.id, enabled);
    await this.reloadSources();
  }

  private async togglePinned(source: Source): Promise<void> {
    await this.repository.setSourcePinned(source.id, !source.isPinned);
    await this.reloadSources();
  }

  private async enableAllSources(): Promise<void> {
    await this.repository.setAllSourcesEnabled(true);
    await this.reloadSources();
  }

  private async disableAllSources(): Promise<void> {
    await this.repository.setAllSourcesEnabled(false);
    await this.reloadSources();
  }

  build() {
    HdsNavigation() {
      Column() {
        Column({ space: 12 }) {
        Row({ space: 8 }) {
          Button({ type: ButtonType.Capsule }) {
            Row({ space: 6 }) {
              SymbolGlyph($r('sys.symbol.magnifyingglass'))
                .fontSize(16)
                .fontColor([$r('app.color.accent')])
              Text($r('app.string.browse_global_search'))
                .fontSize(14)
                .fontColor($r('app.color.accent'))
            }
          }
          .layoutWeight(1)
          .height(40)
          .backgroundColor($r('app.color.surface_variant'))
          .onClick(() => {
            router.pushUrl({ url: 'pages/browse/GlobalSearchPage' });
          })

          Button({ type: ButtonType.Capsule }) {
            Row({ space: 6 }) {
              SymbolGlyph($r('sys.symbol.arrow_right'))
                .fontSize(16)
                .fontColor([$r('app.color.accent')])
              Text($r('app.string.action_migrate'))
                .fontSize(14)
                .fontColor($r('app.color.accent'))
            }
          }
          .layoutWeight(1)
          .height(40)
          .backgroundColor($r('app.color.surface_variant'))
          .onClick(() => {
            router.pushUrl({ url: 'pages/migration/MigrateSourceListPage' });
          })

          Button({ type: ButtonType.Capsule }) {
            SymbolGlyph($r('sys.symbol.gearshape'))
              .fontSize(16)
              .fontColor([$r('app.color.text_primary')])
          }
          .width(40)
          .height(40)
          .backgroundColor($r('app.color.surface_variant'))
          .onClick(() => {
            this.showManagePanel = !this.showManagePanel;
          })
        }

        if (this.showManagePanel) {
          Row({ space: 8 }) {
            Button($r('app.string.source_enable_all'))
              .type(ButtonType.Capsule)
              .layoutWeight(1)
              .height(36)
              .fontSize(12)
              .backgroundColor($r('app.color.surface_variant'))
              .onClick(() => {
                this.enableAllSources();
              })
            Button($r('app.string.source_disable_all'))
              .type(ButtonType.Capsule)
              .layoutWeight(1)
              .height(36)
              .fontSize(12)
              .backgroundColor($r('app.color.surface_variant'))
              .onClick(() => {
                this.disableAllSources();
              })
          }
        }

        Row({ space: 8 }) {
          Button(this.categoryFilter === 0 ? $r('app.string.browse_cat_all') : $r('app.string.browse_cat_all'))
            .type(ButtonType.Capsule)
            .fontColor(this.categoryFilter === 0 ? Color.White : $r('app.color.text_primary'))
            .backgroundColor(this.categoryFilter === 0 ? $r('app.color.accent') : $r('app.color.surface_variant'))
            .onClick(() => {
              this.categoryFilter = 0;
              this.reloadSources();
            })
          Button($r('app.string.browse_cat_chinese'))
            .type(ButtonType.Capsule)
            .fontColor(this.categoryFilter === 1 ? Color.White : $r('app.color.text_primary'))
            .backgroundColor(this.categoryFilter === 1 ? $r('app.color.accent') : $r('app.color.surface_variant'))
            .onClick(() => {
              this.categoryFilter = 1;
              this.reloadSources();
            })
          Button($r('app.string.browse_cat_multilang'))
            .type(ButtonType.Capsule)
            .fontColor(this.categoryFilter === 2 ? Color.White : $r('app.color.text_primary'))
            .backgroundColor(this.categoryFilter === 2 ? $r('app.color.accent') : $r('app.color.surface_variant'))
            .onClick(() => {
              this.categoryFilter = 2;
              this.reloadSources();
            })
        }

        Text($r('app.string.browse_extensions'))
          .fontSize(16)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_primary'))
          .width('100%')

        Text(`${ExtensionCatalog.BUILTIN_REPO_LABEL} · ${ExtensionCatalog.DISTRIBUTION_MODEL}`)
          .fontSize(11)
          .fontColor($r('app.color.text_tertiary'))
          .width('100%')
        }
        .width('100%')
        .padding({
          left: PageContentInsets.tabPageHorizontalVp(),
          right: PageContentInsets.tabPageHorizontalVp(),
          top: PageContentInsets.tabPageTopVp()
        })

        if (this.sources.length === 0) {
          Column() {
            EmptyStateView({
              title: $r('app.string.browse_empty_title'),
              description: $r('app.string.browse_empty_desc'),
              symbol: $r('sys.symbol.link')
            })
          }
          .layoutWeight(1)
          .width('100%')
          .padding({
            left: PageContentInsets.tabPageHorizontalVp(),
            right: PageContentInsets.tabPageHorizontalVp(),
            bottom: PageContentInsets.tabPageBottomVp(this.navigationBarHeightVp)
          })
          .justifyContent(FlexAlign.Center)
        } else {
          List({ scroller: this.listScroller, space: 8 }) {
            ForEach(this.sources, (source: Source) => {
              ListItem() {
                Row({ space: 12 }) {
                  Column() {
                    SymbolGlyph(source.isPinned ? $r('sys.symbol.pin_fill') : $r('sys.symbol.square_grid_2x2'))
                      .fontSize(24)
                      .fontColor([$r('app.color.accent')])
                  }
                  .width(48)
                  .height(48)
                  .justifyContent(FlexAlign.Center)
                  .alignItems(HorizontalAlign.Center)
                  .backgroundColor($r('app.color.surface_variant'))
                  .borderRadius(12)
                  .onClick(() => {
                    this.togglePinned(source);
                  })

                  Column({ space: 4 }) {
                    Row({ space: 6 }) {
                      Text(source.name)
                        .fontSize(16)
                        .fontWeight(FontWeight.Medium)
                        .fontColor($r('app.color.text_primary'))
                      if (source.isInternal) {
                        Text($r('app.string.browse_internal_badge'))
                          .fontSize(10)
                          .fontColor($r('app.color.accent'))
                          .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                          .backgroundColor($r('app.color.surface_variant'))
                          .borderRadius(6)
                      }
                    }
                    Row({ space: 8 }) {
                      Text(source.lang)
                        .fontSize(12)
                        .fontColor($r('app.color.text_secondary'))
                      if (source.supportsLatest) {
                        Text($r('app.string.browse_supports_latest'))
                          .fontSize(10)
                          .fontColor($r('app.color.text_tertiary'))
                      }
                    }
                  }
                  .alignItems(HorizontalAlign.Start)
                  .layoutWeight(1)

                  Toggle({ type: ToggleType.Switch, isOn: source.isEnabled })
                    .selectedColor($r('app.color.accent'))
                    .onChange((isOn: boolean) => {
                      this.toggleEnabled(source, isOn);
                    })
                }
                .width('100%')
                .padding(12)
                .backgroundColor($r('app.color.surface'))
                .borderRadius(12)
                .opacity(source.isEnabled ? 1 : 0.55)
                .onClick(() => {
                  this.openSource(source);
                })
              }
            }, (source: Source) => `${source.id}_${source.isEnabled}_${source.isPinned}`)
          }
          .layoutWeight(1)
          .width('100%')
          .padding({
            left: PageContentInsets.tabPageHorizontalVp(),
            right: PageContentInsets.tabPageHorizontalVp(),
            bottom: PageContentInsets.tabPageBottomVp(this.navigationBarHeightVp)
          })
          .scrollBar(BarState.Off)
          .clip(false)
        }
      }
      .width('100%')
      .height('100%')
      .clip(false)
      .onVisibleAreaChange([0.0, 1.0], (isVisible: boolean) => {
        if (isVisible) {
          this.reloadSources();
        }
      })
    }
    .titleBar(HdsNavigationHelper.createTabListTitleBar($r('app.string.tab_browse'), this.navEffect))
    .titleMode(HdsNavigationHelper.tabTitleMode())
    .hideBackButton(true)
    .bindToScrollable(HdsNavigationHelper.tabListScrollTargets(this.listScroller))
    .ignoreLayoutSafeArea([LayoutSafeAreaType.SYSTEM], [LayoutSafeAreaEdge.TOP])
  }
}
