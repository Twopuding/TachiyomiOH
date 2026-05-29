import { GenreTagHelper } from '../../common/GenreTagHelper';
import { createSource, Source } from '../../model/Source';
import { SourceIds } from '../SourceIds';
import { MangaCatalogItem, MangaCatalogPage, createCatalogItem } from '../MangaCatalogItem';
import { MangaSource } from '../MangaSource';
import { SourceChapter, createSourceChapter } from '../SourceChapter';
import { RecommendItem } from '../../model/RecommendItem';
import { MangaDexApi } from './MangaDexApi';
import {
  MangaDexAuthorAttributes,
  MangaDexChapterAttributes,
  MangaDexCollectionResponse,
  MangaDexCoverAttributes,
  MangaDexEntity,
  MangaDexIncludedEntity,
  MangaDexMangaAttributes,
  MangaDexTagRef
} from './MangaDexDto';

const SOURCE_NAME = 'MangaDex';
const BASE_URL = 'https://mangadex.org';

/**
 * Built-in MangaDex source (official API v5).
 */
export class MangaDexSource implements MangaSource {
  private readonly api = new MangaDexApi();

  getDescriptor(): Source {
    return createSource(
      SourceIds.MANGADEX,
      SOURCE_NAME,
      SourceIds.MANGADEX_LANG,
      SourceIds.MANGADEX_VERSION,
      0,
      true,
      true,
      true,
      BASE_URL,
      'eu.kanade.tachiyomi.extension.all.mangadex',
      false,
      false,
      'multilang'
    );
  }

  isAvailable(): boolean {
    return true;
  }

  async fetchPopular(page: number): Promise<MangaCatalogPage> {
    const list = await this.api.fetchPopular(page);
    return this.mapMangaPage(list, page);
  }

  async fetchLatest(page: number): Promise<MangaCatalogPage> {
    const list = await this.api.fetchLatest(page);
    return this.mapMangaPage(list, page);
  }

  async search(query: string, page: number): Promise<MangaCatalogPage> {
    const trimmed = query.trim();
    if (trimmed.length === 0) {
      return this.fetchPopular(page);
    }
    const list = await this.api.search(trimmed, page);
    return this.mapMangaPage(list, page);
  }

  async fetchMangaDetails(comicUrl: string): Promise<MangaCatalogItem> {
    const mangaId = MangaDexApi.extractMangaId(comicUrl);
    const response = await this.api.fetchMangaDetails(mangaId);
    const descriptor = this.getDescriptor();
    return this.entityToCatalog(response.data, descriptor.id, descriptor.name, response.included);
  }

  async fetchChapterList(comicUrl: string): Promise<SourceChapter[]> {
    const mangaId = MangaDexApi.extractMangaId(comicUrl);
    const feed = await this.api.fetchChapterFeed(mangaId);
    const chapters: SourceChapter[] = [];
    for (let i = 0; i < feed.data.length; i++) {
      chapters.push(this.chapterEntityToSource(feed.data[i], mangaId, i));
    }
    return chapters;
  }

  async fetchPageList(chapterUrl: string): Promise<string[]> {
    const chapterId = MangaDexApi.extractChapterId(chapterUrl);
    return await this.api.fetchChapterPages(chapterId);
  }

  /**
   * MangaDex similar + related recommendations.
   * @see TachiyomiSY exh/md/similar/MangaDexSimilarPagingSource.kt
   */
  async fetchRecommendations(comicUrl: string): Promise<RecommendItem[]> {
    const mangaId = MangaDexApi.extractMangaId(comicUrl);
    const similarIds = await this.api.fetchSimilarMangaIds(mangaId);
    const relatedIds = await this.api.fetchRelatedMangaIds(mangaId);
    const seen: Record<string, boolean> = {};
    const ids: string[] = [];
    const mergeIds = (list: string[]): void => {
      for (let i = 0; i < list.length; i++) {
        const id = list[i];
        if (id !== mangaId && seen[id] !== true) {
          seen[id] = true;
          ids.push(id);
        }
      }
    };
    mergeIds(relatedIds);
    mergeIds(similarIds);
    if (ids.length === 0) {
      return [];
    }
    const list = await this.api.fetchMangasByIds(ids);
    const descriptor = this.getDescriptor();
    const covers = this.filterIncludedCovers(list.included);
    const authors = this.filterIncludedAuthors(list.included);
    const items: RecommendItem[] = [];
    for (let i = 0; i < list.data.length; i++) {
      const entity = list.data[i];
      const catalog = this.entityToCatalog(
        entity,
        descriptor.id,
        descriptor.name,
        list.included,
        covers,
        authors
      );
      const item = new RecommendItem();
      item.title = catalog.title;
      item.coverUrl = catalog.coverUrl;
      item.url = MangaDexApi.mangaWebUrl(entity.id);
      item.sourceName = SOURCE_NAME;
      if (item.title.length > 0) {
        items.push(item);
      }
    }
    return items;
  }

  private mapMangaPage(
    list: MangaDexCollectionResponse<MangaDexEntity<MangaDexMangaAttributes>>,
    page: number
  ): MangaCatalogPage {
    const pageResult = new MangaCatalogPage();
    const descriptor = this.getDescriptor();
    const covers = this.filterIncludedCovers(list.included);
    const authors = this.filterIncludedAuthors(list.included);
    for (let i = 0; i < list.data.length; i++) {
      const entity = list.data[i];
      pageResult.items.push(this.entityToCatalog(
        entity,
        descriptor.id,
        descriptor.name,
        list.included,
        covers,
        authors
      ));
    }
    pageResult.hasNextPage = list.offset + list.limit < list.total;
    return pageResult;
  }

  private entityToCatalog(
    entity: MangaDexEntity<MangaDexMangaAttributes>,
    sourceId: number,
    sourceName: string,
    included?: MangaDexIncludedEntity[],
    coverCache?: MangaDexEntity<MangaDexCoverAttributes>[],
    authorCache?: MangaDexEntity<MangaDexAuthorAttributes>[]
  ): MangaCatalogItem {
    const title = MangaDexApi.pickLocalizedText(entity.attributes.title);
    const description = MangaDexApi.pickLocalizedText(entity.attributes.description);
    const covers = coverCache ?? this.filterIncludedCovers(included);
    const authors = authorCache ?? this.filterIncludedAuthors(included);
    const cover = MangaDexApi.resolveCoverUrl(entity.id, entity, covers);
    const author = MangaDexApi.resolveAuthors(entity, authors);
    const genre = MangaDexSource.formatTagsAsGenre(entity.attributes.tags);
    return createCatalogItem(
      title,
      author,
      cover,
      `/manga/${entity.id}`,
      sourceId,
      sourceName,
      description,
      genre
    );
  }

  private static formatTagsAsGenre(tags?: MangaDexTagRef[]): string {
    if (tags === undefined || tags.length === 0) {
      return '';
    }
    const labels: string[] = [];
    for (let i = 0; i < tags.length; i++) {
      const ref = tags[i];
      const attrs = ref.attributes;
      if (attrs === undefined) {
        continue;
      }
      const name = MangaDexApi.pickLocalizedText(attrs.name);
      if (name.length === 0) {
        continue;
      }
      const group = attrs.group ?? '';
      const label = group.length > 0 ? `${group}: ${name}` : name;
      if (labels.indexOf(label) < 0) {
        labels.push(label);
      }
    }
    return GenreTagHelper.join(labels);
  }

  private chapterEntityToSource(
    entity: MangaDexEntity<MangaDexChapterAttributes>,
    mangaId: string,
    sourceOrder: number
  ): SourceChapter {
    const attrs = entity.attributes;
    const vol = attrs.volume ?? '';
    const num = attrs.chapter ?? '';
    let name = attrs.title ?? '';
    if (name.length === 0) {
      name = vol.length > 0 ? `Vol.${vol} Ch.${num}` : `Chapter ${num}`;
    }
    const uploaded = Date.parse(attrs.readableAt);
    const chapterNum = parseFloat(num);
    return createSourceChapter(
      name,
      `/manga/${mangaId}/chapter/${entity.id}`,
      isNaN(uploaded) ? Date.now() : uploaded,
      isNaN(chapterNum) ? sourceOrder : chapterNum,
      sourceOrder
    );
  }

  private parseCoverAttributes(attrs: Record<string, Object>): MangaDexCoverAttributes | null {
    const fileName = attrs['fileName'];
    if (typeof fileName !== 'string' || fileName.length === 0) {
      return null;
    }
    return { fileName: fileName };
  }

  private parseAuthorAttributes(attrs: Record<string, Object>): MangaDexAuthorAttributes | null {
    const name = attrs['name'];
    if (typeof name !== 'string' || name.length === 0) {
      return null;
    }
    return { name: name };
  }

  private filterIncludedCovers(
    included?: MangaDexIncludedEntity[]
  ): MangaDexEntity<MangaDexCoverAttributes>[] {
    const list: MangaDexEntity<MangaDexCoverAttributes>[] = [];
    if (included === undefined) {
      return list;
    }
    for (let i = 0; i < included.length; i++) {
      const item = included[i];
      if (item.type === 'cover_art' && item.attributes !== undefined) {
        const attributes = this.parseCoverAttributes(item.attributes);
        if (attributes !== null) {
          list.push({
            id: item.id,
            type: item.type,
            attributes: attributes
          });
        }
      }
    }
    return list;
  }

  private filterIncludedAuthors(
    included?: MangaDexIncludedEntity[]
  ): MangaDexEntity<MangaDexAuthorAttributes>[] {
    const list: MangaDexEntity<MangaDexAuthorAttributes>[] = [];
    if (included === undefined) {
      return list;
    }
    for (let i = 0; i < included.length; i++) {
      const item = included[i];
      if (item.type === 'author' && item.attributes !== undefined) {
        const attributes = this.parseAuthorAttributes(item.attributes);
        if (attributes !== null) {
          list.push({
            id: item.id,
            type: item.type,
            attributes: attributes
          });
        }
      }
    }
    return list;
  }
}
