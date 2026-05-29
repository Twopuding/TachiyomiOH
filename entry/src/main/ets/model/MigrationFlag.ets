/**
 * Bit flags for manga source migration (aligned with upstream).
 * @see TachiyomiSY mihon/domain/migration/models/MigrationFlag.kt
 */
export enum MigrationFlag {
  CHAPTER = 0b00001,
  CATEGORY = 0b00010,
  CUSTOM_COVER = 0b01000,
  REMOVE_DOWNLOAD = 0b10000,
  NOTES = 0b100000
}

export function migrationFlagFromBit(bit: number): Set<MigrationFlag> {
  const flags = new Set<MigrationFlag>();
  if ((bit & MigrationFlag.CHAPTER) !== 0) {
    flags.add(MigrationFlag.CHAPTER);
  }
  if ((bit & MigrationFlag.CATEGORY) !== 0) {
    flags.add(MigrationFlag.CATEGORY);
  }
  if ((bit & MigrationFlag.CUSTOM_COVER) !== 0) {
    flags.add(MigrationFlag.CUSTOM_COVER);
  }
  if ((bit & MigrationFlag.REMOVE_DOWNLOAD) !== 0) {
    flags.add(MigrationFlag.REMOVE_DOWNLOAD);
  }
  if ((bit & MigrationFlag.NOTES) !== 0) {
    flags.add(MigrationFlag.NOTES);
  }
  return flags;
}

export function migrationFlagToBit(flags: Set<MigrationFlag>): number {
  let bit = 0;
  flags.forEach((flag: MigrationFlag) => {
    bit = bit | flag;
  });
  return bit;
}

/** Default: all flags enabled (matches upstream default). */
export function defaultMigrationFlags(): Set<MigrationFlag> {
  return new Set<MigrationFlag>([
    MigrationFlag.CHAPTER,
    MigrationFlag.CATEGORY,
    MigrationFlag.CUSTOM_COVER,
    MigrationFlag.NOTES,
    MigrationFlag.REMOVE_DOWNLOAD
  ]);
}

export function allMigrationFlagValues(): MigrationFlag[] {
  return [
    MigrationFlag.CHAPTER,
    MigrationFlag.CATEGORY,
    MigrationFlag.CUSTOM_COVER,
    MigrationFlag.NOTES,
    MigrationFlag.REMOVE_DOWNLOAD
  ];
}
