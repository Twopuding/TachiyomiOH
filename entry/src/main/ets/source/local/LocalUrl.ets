const MANGA_PREFIX = 'local:manga:';
const CHAPTER_PREFIX = 'local:chapter:';

export class LocalChapterRef {
  mangaTitle: string = '';
  chapterName: string = '';
}

/** URL keys for local manga / chapters (stored in DB as comic/chapter url). */
export class LocalUrl {
  static manga(title: string): string {
    return `${MANGA_PREFIX}${encodeURIComponent(title)}`;
  }

  static chapter(mangaTitle: string, chapterName: string): string {
    return `${CHAPTER_PREFIX}${encodeURIComponent(mangaTitle)}:${encodeURIComponent(chapterName)}`;
  }

  static parseManga(url: string): string | null {
    if (!url.startsWith(MANGA_PREFIX)) {
      return null;
    }
    return decodeURIComponent(url.substring(MANGA_PREFIX.length));
  }

  static parseChapter(url: string): LocalChapterRef | null {
    if (!url.startsWith(CHAPTER_PREFIX)) {
      return null;
    }
    const body = url.substring(CHAPTER_PREFIX.length);
    const sep = body.indexOf(':');
    if (sep < 0) {
      return null;
    }
    const ref = new LocalChapterRef();
    ref.mangaTitle = decodeURIComponent(body.substring(0, sep));
    ref.chapterName = decodeURIComponent(body.substring(sep + 1));
    return ref;
  }
}
