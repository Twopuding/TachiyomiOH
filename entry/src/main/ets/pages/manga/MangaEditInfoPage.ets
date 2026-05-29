import router from '@ohos.router';
import { HdsNavigation } from '@kit.UIDesignKit';
import { HdsNavigationHelper } from '../../common/HdsNavigationHelper';
import { MangaStatus } from '../../common/MangaStatus';
import { SafeAreaInsets } from '../../common/SafeAreaInsets';
import { Manga, isLocalManga } from '../../model/Manga';
import { MangaRepository } from '../../repository/MangaRepository';

interface EditInfoParams {
  mangaId?: number;
}

/**
 * @see TachiyomiSY EditMangaDialog.kt — custom overlay with og hints
 */
@Entry
@Component
struct MangaEditInfoPage {
  @State mangaId: number = 0;
  @State title: string = '';
  @State author: string = '';
  @State artist: string = '';
  @State thumbnailUrl: string = '';
  @State description: string = '';
  @State genre: string = '';
  @State status: number = MangaStatus.UNKNOWN;
  @State titleHint: string = '';
  @State authorHint: string = '';
  @State artistHint: string = '';
  @State thumbnailHint: string = '';
  @State descriptionHint: string = '';
  @State isLocal: boolean = false;
  @State saving: boolean = false;
  @State errorMessage: string = '';
  @StorageLink(SafeAreaInsets.STATUS_BAR_HEIGHT_VP) statusBarHeightVp: number = 0;
  private repository: MangaRepository = MangaRepository.getInstance();

  aboutToAppear(): void {
    const params = router.getParams() as EditInfoParams;
    if (params.mangaId !== undefined) {
      this.mangaId = params.mangaId;
    }
    this.loadManga();
  }

  private async loadManga(): Promise<void> {
    if (this.mangaId <= 0) {
      return;
    }
    const manga = await this.repository.getMangaById(this.mangaId);
    if (manga === null) {
      this.errorMessage = '漫画不存在';
      return;
    }
    this.isLocal = isLocalManga(manga);
    this.titleHint = this.isLocal && manga.ogTitle !== manga.url ? manga.ogTitle : manga.ogTitle;
    if (this.isLocal) {
      this.titleHint = manga.url;
    }
    this.authorHint = manga.ogAuthor;
    this.artistHint = manga.ogArtist;
    this.thumbnailHint = manga.ogThumbnailUrl;
    this.descriptionHint = MangaEditInfoPage.chopHint(manga.ogDescription, 20);

    if (manga.title !== manga.ogTitle) {
      this.title = manga.title;
    } else {
      this.title = '';
    }
    if (manga.author !== manga.ogAuthor) {
      this.author = manga.author;
    } else {
      this.author = '';
    }
    if (manga.artist !== manga.ogArtist) {
      this.artist = manga.artist;
    } else {
      this.artist = '';
    }
    if (manga.thumbnailUrl !== manga.ogThumbnailUrl) {
      this.thumbnailUrl = manga.thumbnailUrl;
    } else {
      this.thumbnailUrl = '';
    }
    if (manga.description !== manga.ogDescription) {
      this.description = manga.description;
    } else {
      this.description = '';
    }
    if (manga.genre !== manga.ogGenre) {
      this.genre = manga.genre;
    } else {
      this.genre = '';
    }
    if (manga.status !== manga.ogStatus) {
      this.status = manga.status;
    } else {
      this.status = MangaStatus.UNKNOWN;
    }
  }

  private static chopHint(text: string, maxLen: number): string {
    const normalized = text.replace(/\n/g, ' ').trim();
    if (normalized.length <= maxLen) {
      return normalized;
    }
    return `${normalized.substring(0, maxLen)}…`;
  }

  private async save(): Promise<void> {
    if (this.mangaId <= 0 || this.saving) {
      return;
    }
    this.saving = true;
    this.errorMessage = '';
    try {
      const resolvedStatus = this.status === MangaStatus.UNKNOWN ?
        (await this.repository.getMangaById(this.mangaId))?.ogStatus ?? 0 : this.status;
      await this.repository.updateMangaInfo(
        this.mangaId,
        this.title,
        this.author,
        this.artist,
        this.thumbnailUrl,
        this.description,
        this.genre,
        resolvedStatus
      );
      router.back();
    } catch (err) {
      this.errorMessage = err instanceof Error ? err.message : String(err);
    } finally {
      this.saving = false;
    }
  }

  private async resetInfo(): Promise<void> {
    if (this.isLocal) {
      this.title = '';
      this.author = '';
      this.artist = '';
      this.thumbnailUrl = '';
      this.description = '';
      this.genre = '';
      this.status = MangaStatus.UNKNOWN;
      return;
    }
    await this.repository.clearCustomMangaInfo(this.mangaId);
    await this.loadManga();
  }

  private resetTags(): void {
    this.genre = '';
  }

  @Builder
  FieldLabel(label: ResourceStr) {
    Text(label)
      .fontSize(13)
      .fontColor($r('app.color.text_secondary'))
      .width('100%')
  }

  @Builder
  HintText(hint: string) {
    if (hint.length > 0) {
      Text(hint)
        .fontSize(11)
        .fontColor($r('app.color.text_secondary'))
        .width('100%')
        .margin({ top: 2 })
    }
  }

  build() {
    HdsNavigation() {
      Scroll() {
        Column({ space: 12 }) {
          this.FieldLabel($r('app.string.edit_info_title'))
          TextInput({ text: this.title, placeholder: this.titleHint })
            .onChange((value: string) => {
              this.title = value;
            })
          this.HintText(this.titleHint)

          this.FieldLabel($r('app.string.edit_info_author'))
          TextInput({ text: this.author, placeholder: this.authorHint })
            .onChange((value: string) => {
              this.author = value;
            })
          this.HintText(this.authorHint)

          this.FieldLabel($r('app.string.edit_info_artist'))
          TextInput({ text: this.artist, placeholder: this.artistHint })
            .onChange((value: string) => {
              this.artist = value;
            })
          this.HintText(this.artistHint)

          this.FieldLabel($r('app.string.edit_info_cover_url'))
          TextInput({ text: this.thumbnailUrl, placeholder: this.thumbnailHint })
            .onChange((value: string) => {
              this.thumbnailUrl = value;
            })
          this.HintText(this.thumbnailHint)

          this.FieldLabel($r('app.string.edit_info_description'))
          TextArea({ text: this.description, placeholder: this.descriptionHint })
            .height(100)
            .onChange((value: string) => {
              this.description = value;
            })
          this.HintText(this.descriptionHint)

          this.FieldLabel($r('app.string.edit_info_genre'))
          TextInput({ text: this.genre, placeholder: $r('app.string.edit_info_genre_hint') })
            .onChange((value: string) => {
              this.genre = value;
            })

          Row({ space: 8 }) {
            Button($r('app.string.edit_info_reset_tags'))
              .type(ButtonType.Capsule)
              .layoutWeight(1)
              .height(36)
              .fontSize(12)
              .onClick(() => {
                this.resetTags();
              })
            Button($r('app.string.edit_info_reset_info'))
              .type(ButtonType.Capsule)
              .layoutWeight(1)
              .height(36)
              .fontSize(12)
              .onClick(() => {
                this.resetInfo();
              })
          }
          .width('100%')

          this.FieldLabel($r('app.string.edit_info_status'))
          Flex({ wrap: FlexWrap.Wrap }) {
            ForEach(MangaStatus.allSelectable(), (value: number) => {
              Button() {
                Text(MangaStatus.label(value))
                  .fontSize(11)
                  .fontColor(this.status === value ? Color.White : $r('app.color.text_primary'))
              }
              .type(ButtonType.Capsule)
              .height(30)
              .margin({ right: 8, bottom: 8 })
              .backgroundColor(this.status === value ?
                $r('app.color.accent') : $r('app.color.surface_variant'))
              .onClick(() => {
                this.status = value;
              })
            }, (value: number) => `status_${value}`)
          }
          .width('100%')

          if (this.errorMessage.length > 0) {
            Text(this.errorMessage)
              .fontSize(13)
              .fontColor($r('app.color.text_secondary'))
          }

          Button(this.saving ? $r('app.string.action_saving') : $r('app.string.action_save'))
            .type(ButtonType.Capsule)
            .width('100%')
            .height(44)
            .backgroundColor($r('app.color.accent'))
            .fontColor(Color.White)
            .enabled(!this.saving)
            .onClick(() => {
              this.save();
            })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8, bottom: 24 })
      }
      .layoutWeight(1)
    }
    .backgroundColor($r('app.color.page_background'))
    .titleBar(HdsNavigationHelper.createSecondaryTitleBar($r('app.string.action_edit_info')))
    .titleMode(HdsNavigationHelper.tabTitleMode())
    .padding({ top: SafeAreaInsets.topInsetVp(this.statusBarHeightVp) })
  }
}
