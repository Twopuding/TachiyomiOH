import { common } from '@kit.AbilityKit';
import { fileIo } from '@kit.CoreFileKit';
import { hilog } from '@kit.PerformanceAnalysisKit';
import { CustomMangaInfo, isCustomMangaInfoEmpty } from '../model/CustomMangaInfo';

const DOMAIN = 0x0000;
const TAG = 'CustomMangaRepo';
const EDITS_FILE = 'edits.json';

interface MangaJsonRecord {
  id?: number;
  title?: string;
  author?: string;
  artist?: string;
  thumbnailUrl?: string;
  description?: string;
  genre?: string[];
  status?: number;
}

interface EditsFilePayload {
  mangas?: MangaJsonRecord[];
}

/**
 * Persists custom manga info overlays (aligned with SY edits.json).
 * @see TachiyomiSY CustomMangaRepositoryImpl.kt
 */
export class CustomMangaRepository {
  private static instance: CustomMangaRepository | null = null;
  private editsPath: string = '';
  private cache: Map<number, CustomMangaInfo> = new Map();
  private loaded: boolean = false;

  static getInstance(): CustomMangaRepository {
    if (CustomMangaRepository.instance === null) {
      CustomMangaRepository.instance = new CustomMangaRepository();
    }
    return CustomMangaRepository.instance;
  }

  async init(context: common.Context): Promise<void> {
    this.editsPath = `${context.filesDir}/${EDITS_FILE}`;
    await this.ensureLoaded();
  }

  get(mangaId: number): CustomMangaInfo | null {
    return this.cache.get(mangaId) ?? null;
  }

  async set(info: CustomMangaInfo): Promise<void> {
    await this.ensureLoaded();
    if (isCustomMangaInfoEmpty(info)) {
      this.cache.delete(info.id);
    } else {
      this.cache.set(info.id, info);
    }
    await this.persist();
  }

  async remove(mangaId: number): Promise<void> {
    await this.ensureLoaded();
    this.cache.delete(mangaId);
    await this.persist();
  }

  private async ensureLoaded(): Promise<void> {
    if (this.loaded) {
      return;
    }
    this.cache = await this.loadFromDisk();
    this.loaded = true;
  }

  private async loadFromDisk(): Promise<Map<number, CustomMangaInfo>> {
    const map = new Map<number, CustomMangaInfo>();
    if (this.editsPath.length === 0) {
      return map;
    }
    try {
      const text = CustomMangaRepository.readTextFile(this.editsPath);
      if (text.length === 0) {
        return map;
      }
      const payload = JSON.parse(text) as EditsFilePayload;
      const records = payload.mangas;
      if (records === undefined) {
        return map;
      }
      for (let i = 0; i < records.length; i++) {
        const row = records[i];
        const info = CustomMangaRepository.jsonToInfo(row);
        if (info !== null) {
          map.set(info.id, info);
        }
      }
    } catch (err) {
      hilog.warn(DOMAIN, TAG, 'Failed to load edits.json: %{public}s', String(err));
    }
    return map;
  }

  private static jsonToInfo(row: MangaJsonRecord): CustomMangaInfo | null {
    if (row.id === undefined || row.id <= 0) {
      return null;
    }
    const info = new CustomMangaInfo();
    info.id = row.id;
    const title = row.title?.trim();
    info.title = (title !== undefined && title.length > 0) ? title : null;
    info.author = CustomMangaRepository.nullIfBlank(row.author);
    info.artist = CustomMangaRepository.nullIfBlank(row.artist);
    info.thumbnailUrl = CustomMangaRepository.nullIfBlank(row.thumbnailUrl);
    info.description = CustomMangaRepository.nullIfBlank(row.description);
    if (row.genre !== undefined && row.genre.length > 0) {
      info.genre = row.genre.join(', ');
    } else {
      info.genre = null;
    }
    const status = row.status;
    info.status = (status !== undefined && status !== 0) ? status : null;
    return info;
  }

  private static nullIfBlank(value: string | undefined): string | null {
    if (value === undefined) {
      return null;
    }
    const trimmed = value.trim();
    return trimmed.length > 0 ? trimmed : null;
  }

  private async persist(): Promise<void> {
    if (this.editsPath.length === 0) {
      return;
    }
    const records: MangaJsonRecord[] = [];
    this.cache.forEach((info: CustomMangaInfo) => {
      records.push(CustomMangaRepository.infoToJson(info));
    });
    if (records.length === 0) {
      CustomMangaRepository.deleteFileIfExists(this.editsPath);
      return;
    }
    const payload: EditsFilePayload = { mangas: records };
    CustomMangaRepository.writeTextFile(this.editsPath, JSON.stringify(payload));
  }

  private static infoToJson(info: CustomMangaInfo): MangaJsonRecord {
    const genreList: string[] = [];
    if (info.genre !== null && info.genre.length > 0) {
      const parts = info.genre.split(',');
      for (let i = 0; i < parts.length; i++) {
        const tag = parts[i].trim();
        if (tag.length > 0) {
          genreList.push(tag);
        }
      }
    }
    return {
      id: info.id,
      title: info.title ?? undefined,
      author: info.author ?? undefined,
      artist: info.artist ?? undefined,
      thumbnailUrl: info.thumbnailUrl ?? undefined,
      description: info.description ?? undefined,
      genre: genreList.length > 0 ? genreList : undefined,
      status: info.status ?? undefined
    };
  }

  private static readTextFile(path: string): string {
    try {
      const stat = fileIo.statSync(path);
      if (!stat.isFile()) {
        return '';
      }
      const file = fileIo.openSync(path, fileIo.OpenMode.READ_ONLY);
      const buffer = new ArrayBuffer(stat.size);
      fileIo.readSync(file.fd, buffer);
      fileIo.closeSync(file);
      const bytes = new Uint8Array(buffer);
      let text = '';
      for (let i = 0; i < bytes.length; i++) {
        text += String.fromCharCode(bytes[i]);
      }
      return text;
    } catch (_err) {
      return '';
    }
  }

  private static writeTextFile(path: string, text: string): void {
    const file = fileIo.openSync(path, fileIo.OpenMode.CREATE | fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.TRUNC);
    fileIo.writeSync(file.fd, text);
    fileIo.closeSync(file);
  }

  private static deleteFileIfExists(path: string): void {
    try {
      fileIo.unlinkSync(path);
    } catch (_err) {
      // ignore
    }
  }
}
