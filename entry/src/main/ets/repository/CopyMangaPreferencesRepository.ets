import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { CopyMangaConstants } from '../source/copymanga/CopyMangaConstants';

const PREFS_NAME = 'copymanga_extension_prefs';
const KEY_DOMAIN_INDEX = 'domain';
const KEY_RESOLUTION = 'resolution';
const KEY_APP_VERSION = 'appVersion';
const KEY_HIDE_DEFAULT_GROUP = 'hideDefaultChapterGroup';
const KEY_LOGIN_SEARCH = 'loginSearch2';
const KEY_CHAPTER_COMMENTS = 'chapterComments';
const KEY_SHOW_SC_TITLE = 'showSCTitle';
const KEY_TOKEN = 'authToken';

/**
 * Per-source prefs aligned with copymanga-copy20 v1.4.80.
 */
export class CopyMangaPreferencesRepository {
  private static instance: CopyMangaPreferencesRepository | null = null;
  private prefs: preferences.Preferences | null = null;
  private initPromise: Promise<void> | null = null;
  private domainIndex: number = CopyMangaConstants.DEFAULT_DOMAIN_INDEX;
  private resolution: string = CopyMangaConstants.DEFAULT_RESOLUTION;
  private appVersion: string = CopyMangaConstants.DEFAULT_APP_VERSION;
  private hideDefaultChapterGroup: string = '';
  private loginSearch: boolean = false;
  private chapterComments: boolean = false;
  private showScTitle: boolean = false;
  private authToken: string = '';

  static getInstance(): CopyMangaPreferencesRepository {
    if (CopyMangaPreferencesRepository.instance === null) {
      CopyMangaPreferencesRepository.instance = new CopyMangaPreferencesRepository();
    }
    return CopyMangaPreferencesRepository.instance;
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
    const rawDomain = await this.prefs.get(KEY_DOMAIN_INDEX, String(CopyMangaConstants.DEFAULT_DOMAIN_INDEX)) as string;
    const parsed = parseInt(rawDomain, 10);
    this.domainIndex = CopyMangaConstants.isValidDomainIndex(parsed)
      ? parsed
      : CopyMangaConstants.DEFAULT_DOMAIN_INDEX;
    const rawResolution = await this.prefs.get(KEY_RESOLUTION, CopyMangaConstants.DEFAULT_RESOLUTION) as string;
    this.resolution = CopyMangaConstants.RESOLUTIONS.indexOf(rawResolution) >= 0
      ? rawResolution
      : CopyMangaConstants.DEFAULT_RESOLUTION;
    this.appVersion = await this.prefs.get(KEY_APP_VERSION, CopyMangaConstants.DEFAULT_APP_VERSION) as string;
    this.hideDefaultChapterGroup = await this.prefs.get(KEY_HIDE_DEFAULT_GROUP, '') as string;
    this.loginSearch = await this.prefs.get(KEY_LOGIN_SEARCH, false) as boolean;
    this.chapterComments = await this.prefs.get(KEY_CHAPTER_COMMENTS, false) as boolean;
    this.showScTitle = await this.prefs.get(KEY_SHOW_SC_TITLE, false) as boolean;
    this.authToken = await this.prefs.get(KEY_TOKEN, '') as string;
  }

  getDomainIndex(): number {
    return this.domainIndex;
  }

  getResolution(): string {
    return this.resolution;
  }

  getAppVersion(): string {
    return this.appVersion.length > 0 ? this.appVersion : CopyMangaConstants.DEFAULT_APP_VERSION;
  }

  getHideDefaultChapterGroup(): string {
    return this.hideDefaultChapterGroup;
  }

  isLoginSearchEnabled(): boolean {
    return this.loginSearch;
  }

  isChapterCommentsEnabled(): boolean {
    return this.chapterComments;
  }

  isShowScTitleEnabled(): boolean {
    return this.showScTitle;
  }

  getAuthToken(): string {
    return this.authToken;
  }

  isLoggedIn(): boolean {
    return this.authToken.trim().length > 0;
  }

  async setDomainIndex(index: number): Promise<void> {
    await this.ensureReady();
    if (!CopyMangaConstants.isValidDomainIndex(index)) {
      return;
    }
    this.domainIndex = index;
    await this.prefs!.put(KEY_DOMAIN_INDEX, String(index));
    await this.prefs!.flush();
  }

  async setResolution(value: string): Promise<void> {
    await this.ensureReady();
    if (CopyMangaConstants.RESOLUTIONS.indexOf(value) < 0) {
      return;
    }
    this.resolution = value;
    await this.prefs!.put(KEY_RESOLUTION, value);
    await this.prefs!.flush();
  }

  async setAppVersion(value: string): Promise<void> {
    await this.ensureReady();
    this.appVersion = value.trim().length > 0 ? value.trim() : CopyMangaConstants.DEFAULT_APP_VERSION;
    await this.prefs!.put(KEY_APP_VERSION, this.appVersion);
    await this.prefs!.flush();
  }

  async setHideDefaultChapterGroup(value: string): Promise<void> {
    await this.ensureReady();
    this.hideDefaultChapterGroup = value;
    await this.prefs!.put(KEY_HIDE_DEFAULT_GROUP, value);
    await this.prefs!.flush();
  }

  async setLoginSearch(value: boolean): Promise<void> {
    await this.ensureReady();
    this.loginSearch = value;
    await this.prefs!.put(KEY_LOGIN_SEARCH, value);
    await this.prefs!.flush();
  }

  async setChapterComments(value: boolean): Promise<void> {
    await this.ensureReady();
    this.chapterComments = value;
    await this.prefs!.put(KEY_CHAPTER_COMMENTS, value);
    await this.prefs!.flush();
  }

  async setShowScTitle(value: boolean): Promise<void> {
    await this.ensureReady();
    this.showScTitle = value;
    await this.prefs!.put(KEY_SHOW_SC_TITLE, value);
    await this.prefs!.flush();
  }

  async setAuthToken(token: string): Promise<void> {
    await this.ensureReady();
    this.authToken = token;
    await this.prefs!.put(KEY_TOKEN, token);
    await this.prefs!.flush();
  }

  async clearAuthToken(): Promise<void> {
    await this.setAuthToken('');
  }

  private async ensureReady(): Promise<void> {
    if (this.prefs === null) {
      throw new Error('CopyMangaPreferencesRepository not initialized');
    }
  }
}
