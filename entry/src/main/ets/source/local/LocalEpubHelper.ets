import { fileIo } from '@kit.CoreFileKit';
import { LocalArchiveHelper } from './LocalArchiveHelper';
import { LocalFileHelper } from './LocalFileHelper';

/**
 * EPUB page extraction aligned with upstream EpubFile.kt.
 * @see TachiyomiSY core/common/.../EpubFile.kt
 */
export class LocalEpubHelper {
  private static instance: LocalEpubHelper | null = null;

  static getInstance(): LocalEpubHelper {
    if (LocalEpubHelper.instance === null) {
      LocalEpubHelper.instance = new LocalEpubHelper();
    }
    return LocalEpubHelper.instance;
  }

  async getPagePaths(epubPath: string): Promise<string[]> {
    const extracted = await LocalArchiveHelper.getInstance().ensureExtracted(epubPath);
    const packageHref = LocalEpubHelper.readPackageHref(extracted);
    const opfPath = `${extracted}/${packageHref}`;
    const opf = LocalEpubHelper.readText(opfPath);
    if (opf.length === 0) {
      throw new Error('无法解析 EPUB 内容');
    }
    const manifest = LocalEpubHelper.parseManifest(opf);
    const spineIds = LocalEpubHelper.parseSpine(opf);
    const basePath = LocalEpubHelper.parentDir(packageHref);
    const images: string[] = [];
    for (let i = 0; i < spineIds.length; i++) {
      const href = manifest.get(spineIds[i]);
      if (href === undefined) {
        continue;
      }
      const pagePath = LocalEpubHelper.resolvePath(basePath, href);
      const fullPage = `${extracted}/${pagePath}`;
      const html = LocalEpubHelper.readText(fullPage);
      const pageBase = LocalEpubHelper.parentDir(pagePath);
      images.push(...LocalEpubHelper.imagesFromHtml(html, pageBase, extracted));
    }
    if (images.length === 0) {
      throw new Error('EPUB 中未找到图片页');
    }
    return images.map((p: string) => LocalFileHelper.toFileUri(p));
  }

  private static readPackageHref(extractedDir: string): string {
    const containerPath = `${extractedDir}/META-INF/container.xml`;
    const xml = LocalEpubHelper.readText(containerPath);
    const href = LocalEpubHelper.firstAttr(xml, 'rootfile', 'full-path');
    if (href.length > 0) {
      return href;
    }
    return 'OEBPS/content.opf';
  }

  private static parseManifest(opf: string): Map<string, string> {
    const map = new Map<string, string>();
    const itemPattern = /<item\b[^>]*>/gi;
    const items = opf.match(itemPattern) ?? [];
    for (let i = 0; i < items.length; i++) {
      const tag = items[i];
      const media = LocalEpubHelper.attrValue(tag, 'media-type');
      if (media !== 'application/xhtml+xml') {
        continue;
      }
      const id = LocalEpubHelper.attrValue(tag, 'id');
      const href = LocalEpubHelper.attrValue(tag, 'href');
      if (id.length > 0 && href.length > 0) {
        map.set(id, href);
      }
    }
    return map;
  }

  private static parseSpine(opf: string): string[] {
    const ids: string[] = [];
    const itemPattern = /<itemref\b[^>]*>/gi;
    const items = opf.match(itemPattern) ?? [];
    for (let i = 0; i < items.length; i++) {
      const idref = LocalEpubHelper.attrValue(items[i], 'idref');
      if (idref.length > 0) {
        ids.push(idref);
      }
    }
    return ids;
  }

  private static imagesFromHtml(html: string, pageBase: string, extractedDir: string): string[] {
    const paths: string[] = [];
    const imgPattern = /<img\b[^>]*\bsrc=["']([^"']+)["'][^>]*>/gi;
    const imagePattern = /<image\b[^>]*\bxlink:href=["']([^"']+)["'][^>]*>/gi;
    const add = (relative: string): void => {
      const resolved = LocalEpubHelper.resolvePath(pageBase, relative);
      const full = `${extractedDir}/${resolved}`;
      if (LocalFileHelper.isImageFile(LocalFileHelper.fileName(full))) {
        paths.push(full);
      }
    };
    let match: RegExpExecArray | null = imgPattern.exec(html);
    while (match !== null) {
      add(match[1]);
      match = imgPattern.exec(html);
    }
    match = imagePattern.exec(html);
    while (match !== null) {
      add(match[1]);
      match = imagePattern.exec(html);
    }
    return paths;
  }

  private static resolvePath(basePath: string, relativePath: string): string {
    if (relativePath.startsWith('/')) {
      return relativePath.substring(1);
    }
    const baseParts = basePath.length > 0 ? basePath.split('/') : [];
    const relParts = relativePath.split('/');
    const stack: string[] = baseParts.slice();
    for (let i = 0; i < relParts.length; i++) {
      const part = relParts[i];
      if (part.length === 0 || part === '.') {
        continue;
      }
      if (part === '..') {
        if (stack.length > 0) {
          stack.pop();
        }
      } else {
        stack.push(part);
      }
    }
    return stack.join('/');
  }

  private static parentDir(path: string): string {
    const slash = path.lastIndexOf('/');
    return slash >= 0 ? path.substring(0, slash) : '';
  }

  private static readText(path: string): string {
    try {
      return fileIo.readTextSync(path);
    } catch (_err) {
      return '';
    }
  }

  private static firstAttr(xml: string, tag: string, attr: string): string {
    const pattern = new RegExp(`<${tag}\\b[^>]*\\b${attr}=["']([^"']+)["']`, 'i');
    return LocalEpubHelper.firstMatch(xml, pattern);
  }

  private static attrValue(tag: string, attr: string): string {
    const pattern = new RegExp(`\\b${attr}=["']([^"']+)["']`, 'i');
    return LocalEpubHelper.firstMatch(tag, pattern);
  }

  private static firstMatch(text: string, pattern: RegExp): string {
    const match = pattern.exec(text);
    if (match === null || match[1] === undefined) {
      return '';
    }
    return match[1].trim();
  }
}
