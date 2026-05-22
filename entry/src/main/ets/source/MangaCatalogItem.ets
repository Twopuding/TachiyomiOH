/** Remote manga entry returned by an online source (not yet in local DB). */
export class MangaCatalogItem {
  title: string = '';
  author: string = '';
  coverUrl: string = '';
  /** Source-relative path, e.g. /comic/{path_word} */
  url: string = '';
  sourceId: number = 0;
  sourceName: string = '';
  description: string = '';
}

export function createCatalogItem(
  title: string,
  author: string,
  coverUrl: string,
  url: string,
  sourceId: number,
  sourceName: string,
  description: string = ''
): MangaCatalogItem {
  const item = new MangaCatalogItem();
  item.title = title;
  item.author = author;
  item.coverUrl = coverUrl;
  item.url = url;
  item.sourceId = sourceId;
  item.sourceName = sourceName;
  item.description = description;
  return item;
}

export class MangaCatalogPage {
  items: MangaCatalogItem[] = [];
  hasNextPage: boolean = false;
}
