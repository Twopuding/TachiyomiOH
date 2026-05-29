/**
 * Parses manga.genre into display/search tags (aligned with SY comma-separated genre field).
 * @see TachiyomiSY MangaScreen tagsProvider = { state.manga.genre }
 */
export class GenreTagHelper {
  static parse(genre: string): string[] {
    const trimmed = genre.trim();
    if (trimmed.length === 0) {
      return [];
    }
    const parts = trimmed.split(/[,，;；|/]/);
    const tags: string[] = [];
    for (let i = 0; i < parts.length; i++) {
      const tag = parts[i].trim();
      if (tag.length > 0 && tags.indexOf(tag) < 0) {
        tags.push(tag);
      }
    }
    return tags;
  }

  static join(tags: string[]): string {
    return tags.join(', ');
  }
}
