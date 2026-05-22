import { AppPreferences } from '../common/AppPreferences';
import { MangaCatalogItem, MangaCatalogPage } from '../source/MangaCatalogItem';
import { Source } from '../model/Source';
import { SourceCatalogService } from '../repository/SourceCatalogService';
import { SourcePreferencesRepository } from '../repository/SourcePreferencesRepository';
import { SourceRegistry } from '../source/SourceRegistry';

export interface LatestSourceCursor {
  sourceId: number;
  sourceName: string;
  page: number;
  hasNextPage: boolean;
}

export interface LatestFeedResult {
  items: MangaCatalogItem[];
  cursors: LatestSourceCursor[];
}

/**
 * Aggregates "latest" manga from multiple enabled sources (Phase 7 Latest tab).
 */
export class LatestFeedService {
  private static instance: LatestFeedService | null = null;
  private readonly catalog: SourceCatalogService = SourceCatalogService.getInstance();
  private readonly sourcePrefs: SourcePreferencesRepository = SourcePreferencesRepository.getInstance();
  private readonly appPrefs: AppPreferences = AppPreferences.getInstance();

  static getInstance(): LatestFeedService {
    if (LatestFeedService.instance === null) {
      LatestFeedService.instance = new LatestFeedService();
    }
    return LatestFeedService.instance;
  }

  getEligibleSources(): Source[] {
    const all = this.sourcePrefs.applyToSources(SourceRegistry.getInstance().getAllDescriptors());
    const eligible: Source[] = [];
    for (let i = 0; i < all.length; i++) {
      const s = all[i];
      if (!s.isEnabled || !s.supportsLatest) {
        continue;
      }
      if (this.appPrefs.hideNsfw && s.isNsfw) {
        continue;
      }
      if (this.catalog.getUnavailableMessage(s.id) !== null) {
        continue;
      }
      if (!this.appPrefs.isLatestSourceSelected(s.id, true)) {
        continue;
      }
      eligible.push(s);
    }
    return eligible;
  }

  async fetchInitial(): Promise<LatestFeedResult> {
    const sources = this.getEligibleSources();
    const cursors: LatestSourceCursor[] = [];
    const merged: MangaCatalogItem[] = [];
    for (let i = 0; i < sources.length; i++) {
      const source = sources[i];
      try {
        const page = await this.catalog.fetchLatest(source.id, 1);
        merged.push(...page.items);
        cursors.push({
          sourceId: source.id,
          sourceName: source.name,
          page: 1,
          hasNextPage: page.hasNextPage
        });
      } catch (_err) {
        // Skip failing source
      }
    }
    return { items: merged, cursors: cursors };
  }

  async fetchMore(cursors: LatestSourceCursor[]): Promise<LatestFeedResult> {
    const merged: MangaCatalogItem[] = [];
    const nextCursors: LatestSourceCursor[] = [];
    for (let i = 0; i < cursors.length; i++) {
      const cursor = cursors[i];
      if (!cursor.hasNextPage) {
        nextCursors.push(cursor);
        continue;
      }
      const nextPage = cursor.page + 1;
      try {
        const page = await this.catalog.fetchLatest(cursor.sourceId, nextPage);
        merged.push(...page.items);
        nextCursors.push({
          sourceId: cursor.sourceId,
          sourceName: cursor.sourceName,
          page: nextPage,
          hasNextPage: page.hasNextPage
        });
      } catch (_err) {
        nextCursors.push({
          sourceId: cursor.sourceId,
          sourceName: cursor.sourceName,
          page: cursor.page,
          hasNextPage: false
        });
      }
    }
    return { items: merged, cursors: nextCursors };
  }

  hasMorePages(cursors: LatestSourceCursor[]): boolean {
    for (let i = 0; i < cursors.length; i++) {
      if (cursors[i].hasNextPage) {
        return true;
      }
    }
    return false;
  }
}
