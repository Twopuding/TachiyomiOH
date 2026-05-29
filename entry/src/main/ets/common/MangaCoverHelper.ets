import { Manga } from '../model/Manga';

/**
 * Detects user-set cover (thumbnail differs from remote cover or local file URI).
 * @see TachiyomiSY eu/kanade/domain/manga/model/Manga.kt hasCustomCover
 */
export class MangaCoverHelper {
  static hasCustomCover(manga: Manga): boolean {
    const thumb = manga.thumbnailUrl.trim();
    if (thumb.length === 0) {
      return false;
    }
    if (thumb.startsWith('file://') || thumb.startsWith('internal://')) {
      return true;
    }
    const cover = manga.coverUrl.trim();
    return cover.length > 0 && thumb !== cover;
  }
}
