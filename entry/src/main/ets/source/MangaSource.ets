import { MangaCatalogItem, MangaCatalogPage } from './MangaCatalogItem';
import { SourceChapter } from './SourceChapter';
import { Source } from '../model/Source';

/** Contract for built-in online manga sources. */
export interface MangaSource {
  getDescriptor(): Source;
  isAvailable(): boolean;
  fetchPopular(page: number): Promise<MangaCatalogPage>;
  fetchLatest(page: number): Promise<MangaCatalogPage>;
  search(query: string, page: number): Promise<MangaCatalogPage>;
  fetchMangaDetails(comicUrl: string): Promise<MangaCatalogItem>;
  fetchChapterList(comicUrl: string): Promise<SourceChapter[]>;
  fetchPageList(chapterUrl: string): Promise<string[]>;
}
