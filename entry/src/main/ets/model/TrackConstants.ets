export class TrackIds {
  static readonly MYANIMELIST: number = 1;
  static readonly ANILIST: number = 2;
  static readonly KITSU: number = 3;
}

/** @see TachiyomiSY Kitsu companion status constants */
export class KitsuStatus {
  static readonly READING: number = 1;
  static readonly COMPLETED: number = 2;
  static readonly ON_HOLD: number = 3;
  static readonly DROPPED: number = 4;
  static readonly PLAN_TO_READ: number = 5;
}

export class TrackStatus {
  static readonly READING: number = 1;
  static readonly COMPLETED: number = 2;
  static readonly ON_HOLD: number = 3;
  static readonly DROPPED: number = 4;
  static readonly PLAN_TO_READ_MAL: number = 6;
  static readonly REREADING_MAL: number = 7;
  static readonly PLAN_TO_READ_ANILIST: number = 5;
  static readonly REREADING_ANILIST: number = 6;
}

export function trackerDisplayName(syncId: number): string {
  if (syncId === TrackIds.MYANIMELIST) {
    return 'MyAnimeList';
  }
  if (syncId === TrackIds.ANILIST) {
    return 'AniList';
  }
  if (syncId === TrackIds.KITSU) {
    return 'Kitsu';
  }
  return 'Unknown';
}
