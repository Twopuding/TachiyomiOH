export class VomicMangaDto {
  mid: string = '';
  title: string = '';
  cover_img_url: string = '';
  authors_name: string[] = [];
  status: string = '';
  description: string = '';
  categories: string = '';
  site_cn: string = '';
  site_en: string = '';
}

export class VomicChapterDto {
  title: string = '';
  cid: string = '';
  update_time: string = '';
}

export class VomicResponseDto<T> {
  data: T | null = null;
}

export class VomicMangaListDto {
  page: number = 0;
  result_count: number = 0;
  result: VomicMangaDto[] = [];
}

export class VomicRankingDto {
  result: VomicMangaDto[] = [];
}

export class VomicMangaPageResult {
  items: VomicMangaDto[] = [];
  hasNext: boolean = false;
}

export class VomicPageQuery {
  key: string = '';
  time: string = '';
  encrypted: string = '';
}

export class VomicChapterIds {
  mangaId: string = '';
  chapterId: string = '';
}
