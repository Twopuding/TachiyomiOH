export interface CopyMangaResult<T> {
  results: T;
}

export interface CopyMangaListDto<T> {
  total: number;
  limit: number;
  offset: number;
  list: T[];
}

export interface CopyMangaDto {
  name: string;
  path_word: string;
  author: string[];
  cover: string;
  brief?: string;
}

export interface CopyMangaWrapperDto {
  comic: CopyMangaDto;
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
