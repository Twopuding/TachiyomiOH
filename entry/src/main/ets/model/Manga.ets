export class Manga {
  id: number = 0;
  title: string = '';
  author: string = '';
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
  return manga;
}

/** Extract remote comic path stored in legacy category field. */
export function extractRemoteUrl(category: string): string {
  const prefix = 'remote:';
  if (category.startsWith(prefix)) {
    return category.substring(prefix.length);
  }
  return '';
}
