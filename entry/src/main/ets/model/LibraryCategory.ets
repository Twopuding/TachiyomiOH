/** Library shelf category (Mihon `categories` table). */
export class LibraryCategory {
  id: number = 0;
  name: string = '';
  sort: number = 0;
  flags: number = 0;
}

export function createLibraryCategory(
  id: number,
  name: string,
  sort: number,
  flags: number = 0
): LibraryCategory {
  const category = new LibraryCategory();
  category.id = id;
  category.name = name;
  category.sort = sort;
  category.flags = flags;
  return category;
}

/** Default category names seeded on first migration. */
export const DEFAULT_LIBRARY_CATEGORIES: string[] = [
  '在读',
  '完结',
  '计划阅读'
];

/** Legacy seed labels in manga.category before v4. */
export const LEGACY_CATEGORY_LABELS: string[] = [
  'Reading',
  'Completed',
  'Plan to Read'
];
