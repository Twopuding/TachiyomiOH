/** Reading history record (aligned with upstream history.sq). */
export class History {
  id: number = 0;
  mangaId: number = 0;
  chapterId: number = 0;
  lastRead: number = 0;
  lastPageRead: number = 0;
}

export function createHistory(
  id: number,
  mangaId: number,
  chapterId: number,
  lastRead: number,
  lastPageRead: number
): History {
  const h = new History();
  h.id = id;
  h.mangaId = mangaId;
  h.chapterId = chapterId;
  h.lastRead = lastRead;
  h.lastPageRead = lastPageRead;
  return h;
}
