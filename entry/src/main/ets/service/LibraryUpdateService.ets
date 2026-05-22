import { MangaRepository } from '../repository/MangaRepository';
import { Manga } from '../model/Manga';

export interface LibraryUpdateProgress {
  current: number;
  total: number;
  mangaTitle: string;
}

export interface LibraryUpdateResult {
  checked: number;
  updated: number;
  failed: number;
  newChaptersTotal: number;
  errors: string[];
}

/**
 * Pulls new chapters from sources for all library manga with a resolvable URL.
 */
export class LibraryUpdateService {
  private static instance: LibraryUpdateService | null = null;
  private readonly repository: MangaRepository = MangaRepository.getInstance();

  static getInstance(): LibraryUpdateService {
    if (LibraryUpdateService.instance === null) {
      LibraryUpdateService.instance = new LibraryUpdateService();
    }
    return LibraryUpdateService.instance;
  }

  async checkLibraryUpdates(
    onProgress?: (progress: LibraryUpdateProgress) => void
  ): Promise<LibraryUpdateResult> {
    const allManga = await this.repository.getLibraryManga();
    const candidates: Manga[] = [];
    for (let i = 0; i < allManga.length; i++) {
      const manga = allManga[i];
      const comicUrl = this.repository.resolveComicUrl(manga);
      if (comicUrl.length > 0 && !this.repository.getSourceUnavailableMessage(manga.sourceId)) {
        candidates.push(manga);
      }
    }

    const result: LibraryUpdateResult = {
      checked: 0,
      updated: 0,
      failed: 0,
      newChaptersTotal: 0,
      errors: []
    };

    for (let i = 0; i < candidates.length; i++) {
      const manga = candidates[i];
      if (onProgress !== undefined) {
        onProgress({ current: i + 1, total: candidates.length, mangaTitle: manga.title });
      }
      result.checked++;
      const chaptersBefore = await this.repository.getChaptersForManga(manga.id);
      const countBefore = chaptersBefore.length;
      try {
        await this.repository.syncChaptersFromSource(manga.id, true);
        const chaptersAfter = await this.repository.getChaptersForManga(manga.id);
        const newCount = chaptersAfter.length - countBefore;
        if (newCount > 0) {
          result.updated++;
          result.newChaptersTotal += newCount;
        }
      } catch (err) {
        result.failed++;
        const msg = err instanceof Error ? err.message : String(err);
        result.errors.push(`${manga.title}: ${msg}`);
      }
    }
    return result;
  }
}
