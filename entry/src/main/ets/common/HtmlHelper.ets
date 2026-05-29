/**
 * Minimal HTML helpers for built-in scraped sources (no DOM parser on HarmonyOS).
 * @see keiyoushi/extensions-source Baozi.kt (Jsoup selectors)
 */
export class HtmlHelper {
  static resolveUrl(baseUrl: string, href: string): string {
    const trimmed = href.trim();
    if (trimmed.length === 0) {
      return '';
    }
    if (trimmed.startsWith('http://') || trimmed.startsWith('https://')) {
      return trimmed;
    }
    const base = baseUrl.endsWith('/') ? baseUrl.slice(0, -1) : baseUrl;
    if (trimmed.startsWith('/')) {
      const origin = HtmlHelper.originOf(base);
      return origin.length > 0 ? `${origin}${trimmed}` : trimmed;
    }
    return `${base}/${trimmed}`;
  }

  private static originOf(url: string): string {
    const match = url.match(/^(https?:\/\/[^/]+)/i);
    return match !== null ? match[1] : '';
  }

  static firstMatch(html: string, pattern: RegExp): string {
    const match = pattern.exec(html);
    if (match === null || match[1] === undefined) {
      return '';
    }
    return HtmlHelper.decodeEntities(match[1].trim());
  }

  static matchAll(html: string, pattern: RegExp): RegExpExecArray[] {
    const flags = pattern.flags.includes('g') ? pattern.flags : `${pattern.flags}g`;
    const re = new RegExp(pattern.source, flags);
    const results: RegExpExecArray[] = [];
    let match: RegExpExecArray | null = re.exec(html);
    while (match !== null) {
      results.push(match);
      match = re.exec(html);
    }
    return results;
  }

  static decodeEntities(text: string): string {
    return text
      .replace(/&amp;/g, '&')
      .replace(/&lt;/g, '<')
      .replace(/&gt;/g, '>')
      .replace(/&quot;/g, '"')
      .replace(/&#39;/g, "'");
  }
}
