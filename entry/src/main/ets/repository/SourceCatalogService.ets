import { MangaCatalogItem, MangaCatalogPage } from '../source/MangaCatalogItem';
import { MangaSource } from '../source/MangaSource';
import { SourceChapter } from '../source/SourceChapter';
import { SourceRegistry } from '../source/SourceRegistry';
import { StubMangaSource } from '../source/StubMangaSource';
import { SourceIds } from '../source/SourceIds';
import { LocalSourceRepository } from './LocalSourceRepository';
import { CopyMangaSource } from '../source/copymanga/CopyMangaSource';
import { CopyMangaFilterOption, CopyMangaFilterState } from '../source/copymanga/CopyMangaFilters';
import { GenreSearchPlan } from '../model/GenreSearchPlan';

export class SourceCatalogService {
  private static instance: SourceCatalogService | null = null;
  private readonly registry: SourceRegistry = SourceRegistry.getInstance();

  static getInstance(): SourceCatalogService {
    if (SourceCatalogService.instance === null) {
      SourceCatalogService.instance = new SourceCatalogService();
    }
    return SourceCatalogService.instance;
  }

  getRegistry(): SourceRegistry {
    return this.registry;
  }

  resolveSource(sourceId: number): MangaSource | null {
    return this.registry.getSource(sourceId);
  }

  getUnavailableMessage(sourceId: number): string | null {
    if (sourceId === SourceIds.LOCAL) {
      if (!LocalSourceRepository.getInstance().isRootConfigured()) {
        return '请先配置本地漫画目录（标题栏文件夹图标）';
      }
    }
    const source = this.registry.getSource(sourceId);
    if (source instanceof StubMangaSource) {
      return source.getUnavailableReason();
    }
    if (source !== null && !source.isAvailable()) {
      return '图源暂不可用';
    }
    return null;
  }

  async fetchPopular(sourceId: number, page: number): Promise<MangaCatalogPage> {
    const source = this.requireAvailable(sourceId);
    return await source.fetchPopular(page);
  }

  async fetchLatest(sourceId: number, page: number): Promise<MangaCatalogPage> {
    const source = this.requireAvailable(sourceId);
    return await source.fetchLatest(page);
  }

  async search(
    sourceId: number,
    query: string,
    page: number,
    copyMangaFilters?: CopyMangaFilterState
  ): Promise<MangaCatalogPage> {
    const source = this.requireAvailable(sourceId);
    if (source instanceof CopyMangaSource) {
      return await source.search(query, page, copyMangaFilters);
    }
    return await source.search(query, page);
  }

  supportsCopyMangaFilters(sourceId: number): boolean {
    return this.registry.getSource(sourceId) instanceof CopyMangaSource;
  }

  getCopyMangaSource(sourceId: number): CopyMangaSource | null {
    const source = this.registry.getSource(sourceId);
    if (source instanceof CopyMangaSource) {
      return source;
    }
    return null;
  }

  async fetchDetails(sourceId: number, comicUrl: string): Promise<MangaCatalogItem> {
    const source = this.requireAvailable(sourceId);
    return await source.fetchMangaDetails(comicUrl);
  }

  async fetchChapterList(sourceId: number, comicUrl: string): Promise<SourceChapter[]> {
    const source = this.requireAvailable(sourceId);
    return await source.fetchChapterList(comicUrl);
  }

  async fetchPageList(sourceId: number, chapterUrl: string): Promise<string[]> {
    const source = this.requireAvailable(sourceId);
    return await source.fetchPageList(chapterUrl);
  }

  /**
   * @see TachiyomiSY BrowseSourceScreenModel.searchGenre
   */
  async buildGenreSearchPlan(sourceId: number, genreName: string): Promise<GenreSearchPlan> {
    const plan = new GenreSearchPlan();
    const trimmed = genreName.trim();
    plan.query = trimmed;
    const copySource = this.getCopyMangaSource(sourceId);
    if (copySource === null) {
      return plan;
    }
    const filters = copySource.createDefaultFilters();
    await copySource.loadThemeOptions(filters);
    if (this.applyGenreToCopyMangaFilters(filters, trimmed)) {
      plan.copyMangaFilters = filters;
      plan.useCategoryBrowse = true;
      plan.query = '';
      return plan;
    }
    plan.copyMangaFilters = filters;
    return plan;
  }

  private applyGenreToCopyMangaFilters(filters: CopyMangaFilterState, genreName: string): boolean {
    const lower = genreName.toLowerCase();
    const themeIndex = this.findFilterOptionIndex(filters.themeOptions, lower);
    if (themeIndex >= 0) {
      filters.themeIndex = themeIndex;
      return true;
    }
    const topIndex = this.findFilterOptionIndex(CopyMangaFilterState.topOptions(), lower);
    if (topIndex >= 0) {
      filters.topIndex = topIndex;
      return true;
    }
    return false;
  }

  private findFilterOptionIndex(options: CopyMangaFilterOption[], lower: string): number {
    for (let i = 0; i < options.length; i++) {
      if (options[i].label.toLowerCase() === lower) {
        return i;
      }
    }
    return -1;
  }

  async globalSearch(sourceIds: number[], query: string, page: number): Promise<GlobalSearchResult[]> {
    const trimmed = query.trim();
    if (trimmed.length === 0) {
      return [];
    }
    const results: GlobalSearchResult[] = [];
    for (let i = 0; i < sourceIds.length; i++) {
      const sourceId = sourceIds[i];
      const descriptor = this.registry.getSource(sourceId)?.getDescriptor();
      if (descriptor === undefined) {
        continue;
      }
      if (this.getUnavailableMessage(sourceId) !== null) {
        continue;
      }
      try {
        const pageResult = await this.search(sourceId, trimmed, page);
        if (pageResult.items.length > 0) {
          results.push({
            sourceId: sourceId,
            sourceName: descriptor.name,
            items: pageResult.items,
            hasNextPage: pageResult.hasNextPage
          });
        }
      } catch (_err) {
        // Skip failing sources in global search
      }
    }
    return results;
  }

  private requireAvailable(sourceId: number): MangaSource {
    const unavailable = this.getUnavailableMessage(sourceId);
    if (unavailable !== null) {
      throw new Error(unavailable);
    }
    const source = this.registry.getSource(sourceId);
    if (source === null) {
      throw new Error('图源不存在');
    }
    return source;
  }
}

export interface GlobalSearchResult {
  sourceId: number;
  sourceName: string;
  items: MangaCatalogItem[];
  hasNextPage: boolean;
}
