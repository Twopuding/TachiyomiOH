/** Chapter entry from an online source (before persisting to DB). */
export class SourceChapter {
  name: string = '';
  /** Source-relative URL, e.g. /comic/{path}/chapter/{uuid} */
  url: string = '';
  dateUpload: number = 0;
  chapterNumber: number = 0;
  scanlator: string = '';
  sourceOrder: number = 0;
}

export function createSourceChapter(
  name: string,
  url: string,
  dateUpload: number,
  chapterNumber: number,
  sourceOrder: number,
  scanlator: string = ''
): SourceChapter {
  const ch = new SourceChapter();
  ch.name = name;
  ch.url = url;
  ch.dateUpload = dateUpload;
  ch.chapterNumber = chapterNumber;
  ch.sourceOrder = sourceOrder;
  ch.scanlator = scanlator;
  return ch;
}
