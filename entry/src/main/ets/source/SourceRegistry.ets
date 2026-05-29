import { Source } from '../model/Source';
import { SourceIds } from './SourceIds';
import { MangaSource } from './MangaSource';
import { CopyMangaSource } from './copymanga/CopyMangaSource';
import { MangaDexSource } from './mangadex/MangaDexSource';
import { LocalMangaSource } from './local/LocalMangaSource';
import { VomicSource } from './vomic/VomicSource';
import { BaoziSource } from './baozi/BaoziSource';

/**
 * Registry of built-in sources (Phase 5 builtin repository).
 * @see ExtensionCatalog
 */
export class SourceRegistry {
  private static instance: SourceRegistry | null = null;
  private readonly sources: Map<number, MangaSource> = new Map();

  private constructor() {
    this.register(new LocalMangaSource());
    this.register(new CopyMangaSource());
    this.register(new MangaDexSource());
    this.register(new VomicSource());
    this.register(new BaoziSource());
  }

  static getInstance(): SourceRegistry {
    if (SourceRegistry.instance === null) {
      SourceRegistry.instance = new SourceRegistry();
    }
    return SourceRegistry.instance;
  }

  private register(source: MangaSource): void {
    this.sources.set(source.getDescriptor().id, source);
  }

  getAllDescriptors(): Source[] {
    const list: Source[] = [];
    this.sources.forEach((source: MangaSource) => {
      list.push(source.getDescriptor());
    });
    return list;
  }

  getSource(id: number): MangaSource | null {
    return this.sources.get(id) ?? null;
  }

  getEnabledInternalSources(enabledIds: number[]): MangaSource[] {
    const list: MangaSource[] = [];
    for (let i = 0; i < enabledIds.length; i++) {
      const source = this.sources.get(enabledIds[i]);
      if (source !== undefined && source.isAvailable()) {
        list.push(source);
      }
    }
    return list;
  }

  getCopyManga(): CopyMangaSource | null {
    const source = this.sources.get(SourceIds.COPYMANGA);
    if (source instanceof CopyMangaSource) {
      return source;
    }
    return null;
  }

  getMangaDex(): MangaDexSource | null {
    const source = this.sources.get(SourceIds.MANGADEX);
    if (source instanceof MangaDexSource) {
      return source;
    }
    return null;
  }

  getLocal(): LocalMangaSource | null {
    const source = this.sources.get(SourceIds.LOCAL);
    if (source instanceof LocalMangaSource) {
      return source;
    }
    return null;
  }
}
