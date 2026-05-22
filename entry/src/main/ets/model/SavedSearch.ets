export class SavedSearch {
  id: number = 0;
  sourceId: number = 0;
  name: string = '';
  query: string = '';
  createdAt: number = 0;
}

export function createSavedSearch(
  id: number,
  sourceId: number,
  name: string,
  query: string,
  createdAt: number
): SavedSearch {
  const s = new SavedSearch();
  s.id = id;
  s.sourceId = sourceId;
  s.name = name;
  s.query = query;
  s.createdAt = createdAt;
  return s;
}
