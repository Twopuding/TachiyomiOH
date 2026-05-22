import { Manga } from '../model/Manga';
import { MangaCatalogItem } from '../source/MangaCatalogItem';

/**
 * Heuristic webtoon / vertical-strip detection (aligned with TachiyomiSY MangaType).
 */
export class WebtoonDetector {
  static isWebtoonManga(manga: Manga): boolean {
    return WebtoonDetector.matchesSignals(manga.genre, manga.title, manga.sourceName);
  }

  static isWebtoonCatalog(item: MangaCatalogItem): boolean {
    return WebtoonDetector.matchesSignals('', item.title, item.sourceName);
  }

  private static matchesSignals(genre: string, title: string, sourceName: string): boolean {
    const blob = `${genre} ${title} ${sourceName}`.toLowerCase();
    if (blob.includes('webtoon') || blob.includes('manhwa') || blob.includes('条漫')) {
      return true;
    }
    const src = sourceName.toLowerCase();
    return src.includes('webtoons') || src.includes('webtoonxyz');
  }
}
