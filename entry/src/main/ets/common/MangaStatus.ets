/** @see TachiyomiSY source-api SManga status constants */
export class MangaStatus {
  static readonly UNKNOWN: number = 0;
  static readonly ONGOING: number = 1;
  static readonly COMPLETED: number = 2;
  static readonly LICENSED: number = 3;
  static readonly PUBLISHING_FINISHED: number = 4;
  static readonly CANCELLED: number = 5;
  static readonly ON_HIATUS: number = 6;

  static label(status: number): ResourceStr {
    switch (status) {
      case MangaStatus.ONGOING:
        return $r('app.string.manga_status_ongoing');
      case MangaStatus.COMPLETED:
        return $r('app.string.manga_status_completed');
      case MangaStatus.LICENSED:
        return $r('app.string.manga_status_licensed');
      case MangaStatus.PUBLISHING_FINISHED:
        return $r('app.string.manga_status_publishing_finished');
      case MangaStatus.CANCELLED:
        return $r('app.string.manga_status_cancelled');
      case MangaStatus.ON_HIATUS:
        return $r('app.string.manga_status_on_hiatus');
      default:
        return $r('app.string.manga_status_unknown');
    }
  }

  static allSelectable(): number[] {
    return [
      MangaStatus.UNKNOWN,
      MangaStatus.ONGOING,
      MangaStatus.COMPLETED,
      MangaStatus.LICENSED,
      MangaStatus.PUBLISHING_FINISHED,
      MangaStatus.CANCELLED,
      MangaStatus.ON_HIATUS
    ];
  }
}
