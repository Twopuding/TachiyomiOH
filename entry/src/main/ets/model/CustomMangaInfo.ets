/**
 * User-edited manga metadata overlay.
 * @see TachiyomiSY tachiyomi.domain.manga.model.CustomMangaInfo
 */
export class CustomMangaInfo {
  id: number = 0;
  title: string | null = null;
  author: string | null = null;
  artist: string | null = null;
  thumbnailUrl: string | null = null;
  description: string | null = null;
  /** Comma-separated tags, aligned with manga.genre storage. */
  genre: string | null = null;
  status: number | null = null;
}

export function createCustomMangaInfo(id: number): CustomMangaInfo {
  const info = new CustomMangaInfo();
  info.id = id;
  return info;
}

export function isCustomMangaInfoEmpty(info: CustomMangaInfo): boolean {
  return (info.title === null || info.title.length === 0) &&
    info.author === null &&
    info.artist === null &&
    info.thumbnailUrl === null &&
    info.description === null &&
    info.genre === null &&
    info.status === null;
}
