export class ChapterDownload {
  chapterId: number = 0;
  mangaId: number = 0;
  pageCount: number = 0;
  downloadedAt: number = 0;
}

export class ChapterDownloadEntry {
  chapterId: number = 0;
  mangaId: number = 0;
  pageCount: number = 0;
  downloadedAt: number = 0;
  mangaTitle: string = '';
  chapterName: string = '';
  sizeBytes: number = 0;
}

export function createChapterDownload(
  chapterId: number,
  mangaId: number,
  pageCount: number,
  downloadedAt: number
): ChapterDownload {
  const record = new ChapterDownload();
  record.chapterId = chapterId;
  record.mangaId = mangaId;
  record.pageCount = pageCount;
  record.downloadedAt = downloadedAt;
  return record;
}

export function createChapterDownloadEntry(
  chapterId: number,
  mangaId: number,
  pageCount: number,
  downloadedAt: number,
  mangaTitle: string,
  chapterName: string,
  sizeBytes: number
): ChapterDownloadEntry {
  const entry = new ChapterDownloadEntry();
  entry.chapterId = chapterId;
  entry.mangaId = mangaId;
  entry.pageCount = pageCount;
  entry.downloadedAt = downloadedAt;
  entry.mangaTitle = mangaTitle;
  entry.chapterName = chapterName;
  entry.sizeBytes = sizeBytes;
  return entry;
}
