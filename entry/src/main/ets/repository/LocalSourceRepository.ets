import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { picker } from '@kit.CoreFileKit';
import { fileIo, fileUri } from '@kit.CoreFileKit';
import { LocalFileHelper } from '../source/local/LocalFileHelper';

const PREFS_NAME = 'local_source_prefs';
const KEY_ROOT_PATH = 'root_path';
const SUBDIR_NAME = 'manga_local';

export class LocalSourceRepository {
  private static instance: LocalSourceRepository | null = null;
  private prefs: preferences.Preferences | null = null;
  private rootPath: string = '';
  private initPromise: Promise<void> | null = null;

  static getInstance(): LocalSourceRepository {
    if (LocalSourceRepository.instance === null) {
      LocalSourceRepository.instance = new LocalSourceRepository();
    }
    return LocalSourceRepository.instance;
  }

  async init(context: common.Context): Promise<void> {
    if (this.initPromise !== null) {
      return this.initPromise;
    }
    this.initPromise = this.doInit(context);
    return this.initPromise;
  }

  private async doInit(context: common.Context): Promise<void> {
    this.prefs = await preferences.getPreferences(context, PREFS_NAME);
    const defaultRoot = `${context.filesDir}/${SUBDIR_NAME}`;
    const stored = await this.prefs.get(KEY_ROOT_PATH, defaultRoot) as string;
    this.rootPath = stored.length > 0 ? stored : defaultRoot;
    LocalFileHelper.ensureDir(this.rootPath);
  }

  getRootPath(): string {
    return this.rootPath;
  }

  async setRootPath(path: string): Promise<void> {
    await this.ensureReady();
    this.rootPath = path;
    LocalFileHelper.ensureDir(this.rootPath);
    await this.prefs!.put(KEY_ROOT_PATH, path);
    await this.prefs!.flush();
  }

  async resetToDefault(context: common.Context): Promise<void> {
    await this.setRootPath(`${context.filesDir}/${SUBDIR_NAME}`);
  }

  /**
   * User picks any file inside their library folder; its parent directory becomes the root.
   */
  async pickRootFromDocument(context: common.UIAbilityContext): Promise<string> {
    const options = new picker.DocumentSelectOptions();
    options.maxSelectNumber = 1;
    const documentPicker = new picker.DocumentViewPicker(context);
    const uris = await documentPicker.select(options);
    if (uris.length === 0) {
      throw new Error('未选择文件');
    }
    const filePath = new fileUri.FileUri(uris[0]).path;
    const slash = filePath.lastIndexOf('/');
    const root = slash > 0 ? filePath.substring(0, slash) : filePath;
    await this.setRootPath(root);
    return root;
  }

  async importCbzFile(context: common.UIAbilityContext): Promise<string> {
    const options = new picker.DocumentSelectOptions();
    options.maxSelectNumber = 1;
    const documentPicker = new picker.DocumentViewPicker(context);
    const uris = await documentPicker.select(options);
    if (uris.length === 0) {
      throw new Error('未选择文件');
    }
    const srcPath = new fileUri.FileUri(uris[0]).path;
    const name = LocalFileHelper.fileName(srcPath);
    if (!LocalFileHelper.isArchiveFile(name)) {
      throw new Error('请选择 CBZ 或 ZIP 文件');
    }
    const dest = `${this.rootPath}/${name}`;
    LocalFileHelper.copyFile(srcPath, dest);
    return dest;
  }

  isRootConfigured(): boolean {
    if (this.rootPath.length === 0) {
      return false;
    }
    try {
      fileIo.statSync(this.rootPath);
      return true;
    } catch (_err) {
      return false;
    }
  }

  private async ensureReady(): Promise<void> {
    if (this.prefs === null) {
      throw new Error('LocalSourceRepository not initialized');
    }
  }
}
