import { CustomMangaInfo } from './CustomMangaInfo';
import { SourceIds } from '../source/SourceIds';

export class Manga {
  id: number = 0;
  /** Display title (custom overlay or og). */
  title: string = '';
  author: string = '';
  artist: string = '';
  coverUrl: string = '';
  /** Source-relative unique URL, e.g. /comic/{path_word} */
  url: string = '';
  description: string = '';
  status: number = 0;
  viewer: number = 0;
  thumbnailUrl: string = '';
  genre: string = '';
  dateAdded: number = 0;
  sourceId: number = 0;
  sourceName: string = '';
  unreadCount: number = 0;
  lastReadChapter: string = '';
  category: string = '';
  isFavorite: boolean = true;
  lastUpdated: number = 0;
  /** User notes (@see TachiyomiSY mangas.notes). */
  notes: string = '';
  /** Source/original values persisted in DB (@see TachiyomiSY Manga.og*). */
  ogTitle: string = '';
  ogAuthor: string = '';
  ogArtist: string = '';
  ogThumbnailUrl: string = '';
  ogDescription: string = '';
  ogGenre: string = '';
  ogStatus: number = 0;
}

export function createManga(
  id: number,
  title: string,
  author: string,
  sourceId: number,
  sourceName: string,
  unreadCount: number,
  lastReadChapter: string,
  category: string,
  lastUpdated: number,
  coverUrl: string = '',
  url: string = '',
  description: string = '',
  genre: string = ''
): Manga {
  const manga = new Manga();
  manga.id = id;
  manga.title = title;
  manga.author = author;
  manga.coverUrl = coverUrl;
  manga.url = url;
  manga.description = description;
  manga.genre = genre;
  manga.sourceId = sourceId;
  manga.sourceName = sourceName;
  manga.unreadCount = unreadCount;
  manga.lastReadChapter = lastReadChapter;
  manga.category = category;
  manga.lastUpdated = lastUpdated;
  manga.dateAdded = lastUpdated > 0 ? lastUpdated : Date.now();
  captureMangaOgFields(manga);
  return manga;
}

/** Copy current DB-backed fields into og* (@see TachiyomiSY MangaMapper). */
export function captureMangaOgFields(manga: Manga): void {
  manga.ogTitle = manga.title;
  manga.ogAuthor = manga.author;
  manga.ogArtist = manga.artist;
  manga.ogThumbnailUrl = manga.thumbnailUrl.length > 0 ? manga.thumbnailUrl : manga.coverUrl;
  manga.ogDescription = manga.description;
  manga.ogGenre = manga.genre;
  manga.ogStatus = manga.status;
}

/**
 * Apply custom overlay to display fields.
 * @see TachiyomiSY Manga.kt customMangaInfo getters
 */
export function applyCustomMangaOverlay(manga: Manga, custom: CustomMangaInfo | null): void {
  if (custom === null) {
    manga.title = manga.ogTitle;
    manga.author = manga.ogAuthor;
    manga.artist = manga.ogArtist;
    manga.thumbnailUrl = manga.ogThumbnailUrl;
    manga.coverUrl = manga.ogThumbnailUrl.length > 0 ? manga.ogThumbnailUrl : manga.coverUrl;
    manga.description = manga.ogDescription;
    manga.genre = manga.ogGenre;
    manga.status = manga.ogStatus;
    return;
  }
  if (custom.title !== null && custom.title.length > 0) {
    manga.title = custom.title;
  } else {
    manga.title = manga.ogTitle;
  }
  manga.author = custom.author !== null ? custom.author : manga.ogAuthor;
  manga.artist = custom.artist !== null ? custom.artist : manga.ogArtist;
  if (custom.thumbnailUrl !== null && custom.thumbnailUrl.length > 0) {
    manga.thumbnailUrl = custom.thumbnailUrl;
    manga.coverUrl = custom.thumbnailUrl;
  } else {
    manga.thumbnailUrl = manga.ogThumbnailUrl;
    if (manga.ogThumbnailUrl.length > 0) {
      manga.coverUrl = manga.ogThumbnailUrl;
    }
  }
  manga.description = custom.description !== null ? custom.description : manga.ogDescription;
  manga.genre = custom.genre !== null ? custom.genre : manga.ogGenre;
  manga.status = custom.status !== null ? custom.status : manga.ogStatus;
}

export function isLocalManga(manga: Manga): boolean {
  return manga.sourceId === SourceIds.LOCAL;
}

export function splitMangaGenre(genre: string): string[] {
  if (genre.length === 0) {
    return [];
  }
  const parts = genre.split(',');
  const result: string[] = [];
  for (let i = 0; i < parts.length; i++) {
    const tag = parts[i].trim();
    if (tag.length > 0) {
      result.push(tag);
    }
  }
  return result;
}

/** Extract remote comic path stored in legacy category field. */
export function extractRemoteUrl(category: string): string {
  const prefix = 'remote:';
  if (category.startsWith(prefix)) {
    return category.substring(prefix.length);
  }
  return '';
}
