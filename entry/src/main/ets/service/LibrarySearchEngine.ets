import { Manga, splitMangaGenre } from '../model/Manga';
import { MangaTrack } from '../model/MangaTrack';
import { trackerDisplayName } from '../model/TrackConstants';
import { TrackService, TrackerLoginState } from '../track/TrackService';

/**
 * Parsed library search query (@see TachiyomiSY exh.search.SearchEngine).
 */
export class LibrarySearchEngine {
  private queryCache: Map<string, LibraryQueryComponent[]> = new Map();

  parseQuery(query: string, enableWildcard: boolean = true): LibraryQueryComponent[] {
    const cached = this.queryCache.get(query);
    if (cached !== undefined) {
      return cached;
    }
    const parsed = this.parseQueryInternal(query.toLowerCase(), enableWildcard);
    this.queryCache.set(query, parsed);
    return parsed;
  }

  filterMangaList(
    mangaList: Manga[],
    query: string,
    tracksByMangaId: Map<number, MangaTrack[]>,
    loggedInTrackers: TrackerLoginState[]
  ): Manga[] {
    const trimmed = query.trim();
    if (trimmed.length === 0) {
      return mangaList;
    }
    if (trimmed.toLowerCase().startsWith('id:')) {
      const idText = trimmed.substring(3).trim();
      const targetId = Number(idText);
      if (!Number.isNaN(targetId)) {
        return mangaList.filter((m: Manga) => m.id === targetId);
      }
      return [];
    }
    const components = this.parseQuery(trimmed);
    const hasLoggedInTrackers = loggedInTrackers.some((t: TrackerLoginState) => t.loggedIn);
    const result: Manga[] = [];
    for (let i = 0; i < mangaList.length; i++) {
      const manga = mangaList[i];
      const tracks = tracksByMangaId.get(manga.id);
      if (LibrarySearchEngine.matchesManga(
        components,
        manga,
        tracks,
        hasLoggedInTrackers
      )) {
        result.push(manga);
      }
    }
    return result;
  }

  private static matchesManga(
    queries: LibraryQueryComponent[],
    manga: Manga,
    tracks: MangaTrack[] | undefined,
    hasLoggedInTrackers: boolean
  ): boolean {
    for (let i = 0; i < queries.length; i++) {
      const component = queries[i];
      const matched = LibrarySearchEngine.matchComponent(component, manga, tracks, hasLoggedInTrackers);
      if (!matched) {
        return false;
      }
    }
    return true;
  }

  private static matchComponent(
    component: LibraryQueryComponent,
    manga: Manga,
    tracks: MangaTrack[] | undefined,
    hasLoggedInTrackers: boolean
  ): boolean {
    if (component.excluded) {
      return LibrarySearchEngine.matchExcluded(component, manga, tracks, hasLoggedInTrackers);
    }
    return LibrarySearchEngine.matchIncluded(component, manga, tracks, hasLoggedInTrackers);
  }

  private static matchExcluded(
    component: LibraryQueryComponent,
    manga: Manga,
    tracks: MangaTrack[] | undefined,
    hasLoggedInTrackers: boolean
  ): boolean {
    if (component.kind === LibraryQueryKind.TEXT) {
      const query = (component as LibraryTextQuery).asQuery();
      if (query.length === 0) {
        return true;
      }
      return !LibrarySearchEngine.matchIncluded(component, manga, tracks, hasLoggedInTrackers);
    }
    if (component.kind === LibraryQueryKind.NAMESPACE) {
      return !LibrarySearchEngine.matchNamespace(component as LibraryNamespaceQuery, manga);
    }
    return true;
  }

  private static matchIncluded(
    component: LibraryQueryComponent,
    manga: Manga,
    tracks: MangaTrack[] | undefined,
    hasLoggedInTrackers: boolean
  ): boolean {
    if (component.kind === LibraryQueryKind.TEXT) {
      const text = component as LibraryTextQuery;
      const query = text.asQuery();
      const genre = splitMangaGenre(manga.genre);
      const sourceIdString = manga.sourceId.toString();
      return LibrarySearchEngine.containsIgnoreCase(manga.title, query) ||
        LibrarySearchEngine.containsIgnoreCase(manga.author, query) ||
        LibrarySearchEngine.containsIgnoreCase(manga.artist, query) ||
        LibrarySearchEngine.containsIgnoreCase(manga.description, query) ||
        LibrarySearchEngine.containsIgnoreCase(manga.sourceName, query) ||
        sourceIdString === query ||
        (hasLoggedInTrackers && tracks !== undefined &&
          LibrarySearchEngine.filterTracks(query, tracks)) ||
        LibrarySearchEngine.genreContains(genre, query);
    }
    if (component.kind === LibraryQueryKind.NAMESPACE) {
      return LibrarySearchEngine.matchNamespace(component as LibraryNamespaceQuery, manga);
    }
    return true;
  }

  private static matchNamespace(component: LibraryNamespaceQuery, manga: Manga): boolean {
    const tagQuery = component.tag?.asQuery() ?? '';
    const genre = splitMangaGenre(manga.genre);
    if (component.namespace === 'uploader') {
      return tagQuery.length > 0 &&
        LibrarySearchEngine.containsIgnoreCase(manga.notes, tagQuery);
    }
    if (tagQuery.length === 0) {
      return genre.some((g: string) => LibrarySearchEngine.containsIgnoreCase(g, component.namespace));
    }
    return genre.some((g: string) =>
      LibrarySearchEngine.containsIgnoreCase(g, tagQuery) ||
      LibrarySearchEngine.containsIgnoreCase(g, `${component.namespace}:${tagQuery}`)
    );
  }

  private static genreContains(genre: string[], query: string): boolean {
    for (let i = 0; i < genre.length; i++) {
      if (LibrarySearchEngine.containsIgnoreCase(genre[i], query)) {
        return true;
      }
    }
    return false;
  }

  private static filterTracks(constraint: string, tracks: MangaTrack[]): boolean {
    for (let i = 0; i < tracks.length; i++) {
      const track = tracks[i];
      const trackerName = trackerDisplayName(track.syncId);
      if (LibrarySearchEngine.containsIgnoreCase(trackerName, constraint)) {
        return true;
      }
      const statusLabel = TrackService.trackStatusLabel(track.syncId, track.status);
      if (statusLabel.length > 0 && LibrarySearchEngine.containsIgnoreCase(statusLabel, constraint)) {
        return true;
      }
    }
    return false;
  }

  private static containsIgnoreCase(haystack: string, needle: string): boolean {
    if (needle.length === 0) {
      return true;
    }
    return haystack.toLowerCase().includes(needle.toLowerCase());
  }

  private parseQueryInternal(query: string, enableWildcard: boolean): LibraryQueryComponent[] {
    const res: LibraryQueryComponent[] = [];
    let inQuotes = false;
    let queuedRawText = '';
    const queuedText: LibraryTextPart[] = [];
    let namespace: LibraryNamespaceQuery | null = null;
    let nextIsExcluded = false;
    let nextIsExact = false;

    const flushText = (): void => {
      if (queuedRawText.length > 0) {
        queuedText.push(new LibraryStringPart(queuedRawText));
        queuedRawText = '';
      }
    };

    const flushToText = (): LibraryTextQuery => {
      const text = new LibraryTextQuery();
      for (let i = 0; i < queuedText.length; i++) {
        text.parts.push(queuedText[i]);
      }
      queuedText.length = 0;
      return text;
    };

    const flushAll = (): void => {
      flushText();
      if (queuedText.length > 0 || namespace !== null) {
        let component: LibraryQueryComponent;
        if (namespace !== null) {
          namespace.tag = flushToText();
          component = namespace;
          namespace = null;
        } else {
          component = flushToText();
        }
        component.excluded = nextIsExcluded;
        component.exact = nextIsExact;
        nextIsExcluded = false;
        nextIsExact = false;
        res.push(component);
      }
    };

    for (let index = 0; index < query.length; index++) {
      const char = query.charAt(index);
      if (char === '"') {
        inQuotes = !inQuotes;
      } else if (enableWildcard && (char === '?' || char === '_')) {
        flushText();
        queuedText.push(new LibrarySingleWildcard(char));
      } else if (enableWildcard && (char === '*' || char === '%')) {
        flushText();
        queuedText.push(new LibraryMultiWildcard(char));
      } else if (char === '-' && !inQuotes &&
        (queuedRawText.length === 0 || queuedRawText.charAt(queuedRawText.length - 1) === ' ')) {
        nextIsExcluded = true;
      } else if (char === '$') {
        nextIsExact = true;
      } else if (char === ':') {
        flushText();
        let flushed = flushToText().rawTextOnly();
        flushed = LibrarySearchEngine.mapTagAlias(flushed);
        namespace = new LibraryNamespaceQuery(flushed, null);
      } else if (char === ' ' && !inQuotes) {
        flushAll();
      } else {
        queuedRawText += char;
      }
    }
    flushAll();
    return res;
  }

  private static mapTagAlias(namespace: string): string {
    if (namespace === 'a') {
      return 'artist';
    }
    if (namespace === 'c' || namespace === 'char') {
      return 'character';
    }
    if (namespace === 'f') {
      return 'female';
    }
    if (namespace === 'g' || namespace === 'creator' || namespace === 'circle') {
      return 'group';
    }
    if (namespace === 'l' || namespace === 'lang') {
      return 'language';
    }
    if (namespace === 'm') {
      return 'male';
    }
    if (namespace === 'p' || namespace === 'series') {
      return 'parody';
    }
    if (namespace === 'r') {
      return 'reclass';
    }
    return namespace;
  }
}

export enum LibraryQueryKind {
  TEXT = 0,
  NAMESPACE = 1
}

export class LibraryQueryComponent {
  kind: LibraryQueryKind = LibraryQueryKind.TEXT;
  excluded: boolean = false;
  exact: boolean = false;
}

export class LibraryTextQuery extends LibraryQueryComponent {
  parts: LibraryTextPart[] = [];

  constructor() {
    super();
    this.kind = LibraryQueryKind.TEXT;
  }

  asQuery(): string {
    return this.rawTextOnly();
  }

  rawTextOnly(): string {
    let raw = '';
    for (let i = 0; i < this.parts.length; i++) {
      raw += this.parts[i].rawText;
    }
    return raw;
  }
}

export class LibraryNamespaceQuery extends LibraryQueryComponent {
  namespace: string;
  tag: LibraryTextQuery | null;

  constructor(namespace: string, tag: LibraryTextQuery | null) {
    super();
    this.kind = LibraryQueryKind.NAMESPACE;
    this.namespace = namespace;
    this.tag = tag;
  }
}

export abstract class LibraryTextPart {
  abstract rawText: string;
}

export class LibraryStringPart extends LibraryTextPart {
  rawText: string;

  constructor(value: string) {
    super();
    this.rawText = value;
  }
}

export class LibrarySingleWildcard extends LibraryTextPart {
  rawText: string;

  constructor(value: string) {
    super();
    this.rawText = value;
  }
}

export class LibraryMultiWildcard extends LibraryTextPart {
  rawText: string;

  constructor(value: string) {
    super();
    this.rawText = value;
  }
}
