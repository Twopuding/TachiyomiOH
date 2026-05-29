import { CopyMangaFilterState } from '../source/copymanga/CopyMangaFilters';

/** How to run a tag/genre search on a source browse screen. */
export class GenreSearchPlan {
  /** Text query when filter match is unavailable. */
  query: string = '';
  useCategoryBrowse: boolean = false;
  copyMangaFilters: CopyMangaFilterState | null = null;
}
