/** Marker URL for chapter roast / 吐槽 pages in the reader. */
export class CopyMangaComments {
  static readonly PREFIX = 'copymanga://comments?chapter_id=';

  static buildMarkerUrl(chapterId: string): string {
    return `${CopyMangaComments.PREFIX}${encodeURIComponent(chapterId)}`;
  }

  static parseChapterId(url: string): string | null {
    if (!url.startsWith(CopyMangaComments.PREFIX)) {
      return null;
    }
    return decodeURIComponent(url.substring(CopyMangaComments.PREFIX.length));
  }

  static isCommentsPage(url: string): boolean {
    return url.startsWith(CopyMangaComments.PREFIX);
  }
}
