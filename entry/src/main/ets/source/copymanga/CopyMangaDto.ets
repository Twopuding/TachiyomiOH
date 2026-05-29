/** API envelope; `code` 200 = success (copymanga-copy20). */
export interface CopyMangaEnvelope<T> {
  code?: number;
  message?: string;
  results?: T;
}

/** @deprecated Use CopyMangaEnvelope — kept for call-site clarity. */
export interface CopyMangaResult<T> {
  results: T;
}

export interface CopyMangaListDto<T> {
  total: number;
  limit: number;
  offset: number;
  list: T[];
}

export interface CopyMangaValueDto {
  value: number;
  display: string;
}

export interface CopyMangaDto {
  name: string;
  path_word: string;
  author?: CopyMangaKeywordDto[];
  cover: string;
  brief?: string;
  region?: CopyMangaValueDto;
  status?: CopyMangaValueDto;
  theme?: CopyMangaKeywordDto[];
}

export interface CopyMangaWrapperDto {
  comic?: CopyMangaDto;
  groups?: Record<string, CopyMangaKeywordDto>;
}

export interface CopyMangaKeywordDto {
  name: string;
  path_word: string;
}

export interface CopyMangaChapterDto {
  uuid: string;
  name: string;
  comic_path_word: string;
  datetime_created: string;
}

export interface CopyMangaUrlDto {
  url: string | null;
}

export interface CopyMangaChapterPageListDto {
  uuid: string;
  contents: CopyMangaUrlDto[];
  words: number[];
}

export interface CopyMangaChapterPageListWrapperDto {
  show_app: boolean;
  chapter: CopyMangaChapterPageListDto;
}

export interface CopyMangaChapterCommentDto {
  user_name: string;
  comment: string;
}
