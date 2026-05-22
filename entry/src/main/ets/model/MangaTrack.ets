export interface MangaTrack {
  id: number;
  mangaId: number;
  syncId: number;
  remoteId: number;
  libraryId: number;
  title: string;
  lastChapterRead: number;
  totalChapters: number;
  status: number;
  score: number;
  remoteUrl: string;
  startDate: number;
  finishDate: number;
  isPrivate: boolean;
}

export function createMangaTrack(
  id: number,
  mangaId: number,
  syncId: number,
  remoteId: number,
  title: string
): MangaTrack {
  return {
    id,
    mangaId,
    syncId,
    remoteId,
    libraryId: 0,
    title,
    lastChapterRead: 0,
    totalChapters: 0,
    status: 0,
    score: 0,
    remoteUrl: '',
    startDate: 0,
    finishDate: 0,
    isPrivate: false
  };
}

export interface TrackSearchResult {
  syncId: number;
  remoteId: number;
  title: string;
  coverUrl: string;
  totalChapters: number;
  remoteUrl: string;
}
