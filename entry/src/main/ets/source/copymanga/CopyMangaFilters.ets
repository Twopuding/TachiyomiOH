/** Label + API query value (ported from copymanga-copy20 Filters.kt). */
export class CopyMangaFilterOption {
  label: string = '';
  value: string = '';

  constructor(label: string, value: string) {
    this.label = label;
    this.value = value;
  }
}

/** Browse / search filter state for 拷贝漫画. */
export class CopyMangaFilterState {
  searchScopeIndex: number = 0;
  rankIndex: number = 0;
  sortIndex: number = 0;
  sortAscending: boolean = false;
  topIndex: number = 0;
  themeIndex: number = 0;
  /** Loaded from API; first entry is always 「全部」. */
  themeOptions: CopyMangaFilterOption[] = [new CopyMangaFilterOption('全部', '')];
  themesLoaded: boolean = false;
  themesLoading: boolean = false;

  static searchScopeOptions(): CopyMangaFilterOption[] {
    return [
      new CopyMangaFilterOption('全部', ''),
      new CopyMangaFilterOption('名称', 'name'),
      new CopyMangaFilterOption('作者', 'author'),
      new CopyMangaFilterOption('汉化组', 'local')
    ];
  }

  static rankOptions(): CopyMangaFilterOption[] {
    return [
      new CopyMangaFilterOption('不查看', ''),
      new CopyMangaFilterOption('日榜(上升最快)', 'day'),
      new CopyMangaFilterOption('周榜(最近7天)', 'week'),
      new CopyMangaFilterOption('月榜(最近30天)', 'month'),
      new CopyMangaFilterOption('总榜单(即热门排序)', 'total')
    ];
  }

  static sortOptions(): CopyMangaFilterOption[] {
    return [
      new CopyMangaFilterOption('热门', 'popular'),
      new CopyMangaFilterOption('更新时间', 'datetime_updated')
    ];
  }

  static topOptions(): CopyMangaFilterOption[] {
    return [
      new CopyMangaFilterOption('全部', ''),
      new CopyMangaFilterOption('日本', 'japan'),
      new CopyMangaFilterOption('韩国', 'korea'),
      new CopyMangaFilterOption('欧美', 'west'),
      new CopyMangaFilterOption('已完结', 'finish')
    ];
  }

  usesRankEndpoint(): boolean {
    return this.rankIndex > 0;
  }

  hasNonDefaultCategoryFilters(): boolean {
    if (this.rankIndex > 0) {
      return true;
    }
    if (this.topIndex > 0 || this.themeIndex > 0) {
      return true;
    }
    if (this.sortIndex !== 0 || this.sortAscending) {
      return true;
    }
    return false;
  }

  shouldUseFilterBrowse(searchQuery: string): boolean {
    return searchQuery.trim().length === 0 && this.hasNonDefaultCategoryFilters();
  }

  resetCategoryFilters(): void {
    this.rankIndex = 0;
    this.sortIndex = 0;
    this.sortAscending = false;
    this.topIndex = 0;
    this.themeIndex = 0;
  }

  clone(): CopyMangaFilterState {
    const copy = new CopyMangaFilterState();
    copy.searchScopeIndex = this.searchScopeIndex;
    copy.rankIndex = this.rankIndex;
    copy.sortIndex = this.sortIndex;
    copy.sortAscending = this.sortAscending;
    copy.topIndex = this.topIndex;
    copy.themeIndex = this.themeIndex;
    copy.themeOptions = this.themeOptions.slice();
    copy.themesLoaded = this.themesLoaded;
    copy.themesLoading = this.themesLoading;
    return copy;
  }
}
