export class Chapter {
  id: number = 0;
  mangaId: number = 0;
  name: string = '';
  /** Source-relative chapter URL */
  url: string = '';
  scanlator: string = '';
  dateUpload: number = 0;
  isRead: boolean = false;
  isBookmarked: boolean = false;
  chapterNumber: number = 0;
  sourceOrder: number = 0;
  readProgress: number = 0;
  lastPageRead: number = 0;
}

/** @see TachiyomiSY Chapter.isRecognizedNumber */
export function isRecognizedChapterNumber(chapterNumber: number): boolean {
  return chapterNumber >= 0;
}

export function createChapter(
  id: number,
  mangaId: number,
  name: string,
  scanlator: string,
  dateUpload: number,
  chapterNumber: number,
  isRead: boolean = false,
  url: string = '',
  sourceOrder: number = 0
): Chapter {
  const chapter = new Chapter();
  chapter.id = id;
  chapter.mangaId = mangaId;
  chapter.name = name;
  chapter.url = url;
  chapter.scanlator = scanlator;
  chapter.dateUpload = dateUpload;
  chapter.chapterNumber = chapterNumber;
  chapter.isRead = isRead;
  chapter.sourceOrder = sourceOrder;
  return chapter;
}
