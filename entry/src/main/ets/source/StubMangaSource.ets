import { createSource, Source } from '../model/Source';
import { MangaCatalogItem, MangaCatalogPage } from './MangaCatalogItem';
import { SourceChapter } from './SourceChapter';
import { MangaSource } from './MangaSource';

/** Placeholder for copymanga-copy20 extensions not yet ported to ArkTS. */
export class StubMangaSource implements MangaSource {
  private readonly descriptor: Source;
  private readonly unavailableReason: string;

  constructor(
    id: number,
    name: string,
    lang: string,
    baseUrl: string,
    pkgName: string,
    reason: string
  ) {
    this.descriptor = createSource(id, name, lang, 1, 0, false, false, false, baseUrl, pkgName, false, false, 'chinese');
    this.unavailableReason = reason;
  }

  getDescriptor(): Source {
    return this.descriptor;
  }

  isAvailable(): boolean {
    return false;
  }

  getUnavailableReason(): string {
    return this.unavailableReason;
  }

  async fetchPopular(_page: number): Promise<MangaCatalogPage> {
    return new MangaCatalogPage();
  }

  async fetchLatest(_page: number): Promise<MangaCatalogPage> {
    return new MangaCatalogPage();
  }

  async search(_query: string, _page: number): Promise<MangaCatalogPage> {
    return new MangaCatalogPage();
  }

  async fetchMangaDetails(_comicUrl: string): Promise<MangaCatalogItem> {
    throw new Error(this.unavailableReason);
  }

  async fetchChapterList(_comicUrl: string): Promise<SourceChapter[]> {
    throw new Error(this.unavailableReason);
  }

  async fetchPageList(_chapterUrl: string): Promise<string[]> {
    throw new Error(this.unavailableReason);
  }
}
