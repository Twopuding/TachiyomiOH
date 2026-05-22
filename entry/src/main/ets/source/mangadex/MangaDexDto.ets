export interface MangaDexIncludedEntity {
  id: string;
  type: string;
  attributes?: Record<string, Object>;
}

export interface MangaDexCollectionResponse<T> {
  result: string;
  response: string;
  data: T[];
  limit: number;
  offset: number;
  total: number;
  included?: MangaDexIncludedEntity[];
}

export interface MangaDexEntityResponse<T> {
  result: string;
  response: string;
  data: T;
  included?: MangaDexIncludedEntity[];
}

export interface MangaDexEntity<T> {
  id: string;
  type: string;
  attributes: T;
  relationships?: MangaDexRelationship[];
}

export interface MangaDexRelationship {
  id: string;
  type: string;
  attributes?: Record<string, Object>;
}

export interface MangaDexMangaAttributes {
  title: Record<string, string>;
  description?: Record<string, string>;
  status: string;
  tags?: MangaDexTagRef[];
}

export interface MangaDexTagRef {
  id: string;
  type: string;
  attributes?: MangaDexTagAttributes;
}

export interface MangaDexTagAttributes {
  name: Record<string, string>;
  group: string;
}

export interface MangaDexChapterAttributes {
  title: string | null;
  volume: string | null;
  chapter: string | null;
  readableAt: string;
  translatedLanguage: string;
}

export interface MangaDexCoverAttributes {
  fileName: string;
}

export interface MangaDexAuthorAttributes {
  name: string;
}

export interface MangaDexAtHomeResponse {
  result: string;
  baseUrl: string;
  chapter: MangaDexAtHomeChapter;
}

export interface MangaDexAtHomeChapter {
  hash: string;
  data: string[];
  dataSaver: string[];
}
