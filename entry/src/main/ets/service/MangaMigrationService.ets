import { MangaRepository } from '../repository/MangaRepository';

import { SourcePreferencesRepository } from '../repository/SourcePreferencesRepository';

import { MangaCatalogItem } from '../source/MangaCatalogItem';

import { Chapter } from '../model/Chapter';

import { Manga } from '../model/Manga';

import { MangaTrack } from '../model/MangaTrack';

import { MigrationFlag } from '../model/MigrationFlag';

import { TrackService } from '../track/TrackService';

import { ChapterDownloadService } from '../download/ChapterDownloadService';

import { MangaCoverHelper } from '../common/MangaCoverHelper';



export interface MigrateMangaOptions {

  flags: Set<MigrationFlag>;

  /** true = remove source entry; false = keep both (upstream "copy"/共存). */

  replace: boolean;

}



/**

 * Migrates library manga from one source entry to another.

 * @see TachiyomiSY mihon/domain/migration/usecases/MigrateMangaUseCase.kt

 */

export class MangaMigrationService {

  private static instance: MangaMigrationService | null = null;

  private readonly repository: MangaRepository = MangaRepository.getInstance();

  private readonly sourcePrefs: SourcePreferencesRepository = SourcePreferencesRepository.getInstance();

  private readonly downloadService: ChapterDownloadService = ChapterDownloadService.getInstance();



  static getInstance(): MangaMigrationService {

    if (MangaMigrationService.instance === null) {

      MangaMigrationService.instance = new MangaMigrationService();

    }

    return MangaMigrationService.instance;

  }



  async getDefaultFlags(): Promise<Set<MigrationFlag>> {

    return await this.sourcePrefs.getMigrationFlags();

  }



  async saveDefaultFlags(flags: Set<MigrationFlag>): Promise<void> {

    await this.sourcePrefs.setMigrationFlags(flags);

  }



  async getApplicableFlags(fromMangaId: number): Promise<MigrationFlag[]> {

    const fromManga = await this.repository.getMangaById(fromMangaId);

    if (fromManga === null) {

      return [];

    }

    const applicable: MigrationFlag[] = [

      MigrationFlag.CHAPTER,

      MigrationFlag.CATEGORY

    ];

    if (MangaCoverHelper.hasCustomCover(fromManga)) {

      applicable.push(MigrationFlag.CUSTOM_COVER);

    }

    if (fromManga.notes.trim().length > 0) {

      applicable.push(MigrationFlag.NOTES);

    }

    const downloadCount = await this.repository.countDownloadsForManga(fromMangaId);

    if (downloadCount > 0) {

      applicable.push(MigrationFlag.REMOVE_DOWNLOAD);

    }

    return applicable;

  }



  async migrate(fromMangaId: number, targetItem: MangaCatalogItem, options: MigrateMangaOptions): Promise<number> {

    await this.sourcePrefs.setMigrationFlags(options.flags);



    const fromManga = await this.repository.getMangaById(fromMangaId);

    if (fromManga === null) {

      throw new Error('源漫画不存在');

    }



    const targetManga = await this.repository.ensureMangaInLibraryFromCatalog(targetItem);

    await this.repository.syncChaptersFromSource(targetManga.id, true);



    if (options.flags.has(MigrationFlag.CHAPTER)) {

      const fromChapters = await this.repository.getChaptersForManga(fromMangaId);

      const targetChapters = await this.repository.getChaptersForManga(targetManga.id);

      await this.copyChapterProgress(fromChapters, targetChapters);

    }



    if (options.flags.has(MigrationFlag.CATEGORY)) {

      const categoryIds = await this.repository.getCategoryIdsForManga(fromMangaId);

      for (let i = 0; i < categoryIds.length; i++) {

        const catId = categoryIds[i];

        const current = await this.repository.getCategoryIdsForManga(targetManga.id);

        if (current.indexOf(catId) < 0) {

          await this.repository.toggleMangaCategory(targetManga.id, catId);

        }

      }

    }



    const tracks = await this.repository.getTracksForManga(fromMangaId);

    await this.moveTracks(tracks, targetManga.id);



    if (options.flags.has(MigrationFlag.REMOVE_DOWNLOAD)) {

      await this.downloadService.deleteDownloadsForManga(fromMangaId);

    }



    if (options.flags.has(MigrationFlag.CUSTOM_COVER) && MangaCoverHelper.hasCustomCover(fromManga)) {

      targetManga.thumbnailUrl = fromManga.thumbnailUrl;

      targetManga.coverUrl = fromManga.coverUrl.length > 0 ? fromManga.coverUrl : fromManga.thumbnailUrl;

    }



    targetManga.viewer = fromManga.viewer;

    targetManga.isFavorite = true;

    if (options.replace) {

      targetManga.dateAdded = fromManga.dateAdded > 0 ? fromManga.dateAdded : fromManga.lastUpdated;

    } else {

      targetManga.dateAdded = Date.now();

    }

    if (options.flags.has(MigrationFlag.NOTES)) {

      targetManga.notes = fromManga.notes;

    }

    await this.repository.updateManga(targetManga);



    if (options.replace) {

      await this.repository.removeFromLibrary(fromMangaId);

    }



    return targetManga.id;

  }



  private async copyChapterProgress(fromChapters: Chapter[], targetChapters: Chapter[]): Promise<void> {

    let maxRead = -1;

    for (let i = 0; i < fromChapters.length; i++) {

      const ch = fromChapters[i];

      if (ch.isRead && ch.chapterNumber > maxRead) {

        maxRead = ch.chapterNumber;

      }

    }

    for (let i = 0; i < targetChapters.length; i++) {

      const target = targetChapters[i];

      let match: Chapter | null = null;

      for (let j = 0; j < fromChapters.length; j++) {

        const from = fromChapters[j];

        if (from.chapterNumber > 0 && target.chapterNumber > 0 &&

          from.chapterNumber === target.chapterNumber) {

          match = from;

          break;

        }

      }

      if (match !== null) {

        target.isRead = match.isRead;

        target.lastPageRead = match.lastPageRead;

        target.isBookmarked = match.isBookmarked;

        await this.repository.updateChapter(target);

      } else if (maxRead >= 0 && target.chapterNumber > 0 && target.chapterNumber <= maxRead) {

        target.isRead = true;

        await this.repository.updateChapter(target);

      }

    }

  }



  private async moveTracks(tracks: MangaTrack[], targetMangaId: number): Promise<void> {

    const trackService = TrackService.getInstance();

    for (let i = 0; i < tracks.length; i++) {

      const track = tracks[i];

      track.mangaId = targetMangaId;

      track.id = 0;

      await trackService.upsertTrackForMigration(track);

    }

  }

}

