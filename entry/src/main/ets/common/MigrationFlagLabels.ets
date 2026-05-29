import { MigrationFlag } from '../model/MigrationFlag';

/** UI labels for migration flags (@see TachiyomiSY MigrationFlag.getLabel). */
export function migrationFlagLabel(flag: MigrationFlag): Resource {
  switch (flag) {
    case MigrationFlag.CHAPTER:
      return $r('app.string.migration_flag_chapters');
    case MigrationFlag.CATEGORY:
      return $r('app.string.migration_flag_categories');
    case MigrationFlag.CUSTOM_COVER:
      return $r('app.string.migration_flag_custom_cover');
    case MigrationFlag.NOTES:
      return $r('app.string.migration_flag_notes');
    case MigrationFlag.REMOVE_DOWNLOAD:
      return $r('app.string.migration_flag_remove_downloads');
    default:
      return $r('app.string.migration_flag_chapters');
  }
}
