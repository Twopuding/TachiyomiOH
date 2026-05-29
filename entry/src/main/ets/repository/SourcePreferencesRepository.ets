import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { Source } from '../model/Source';
import { BackupSourceFlag, BackupSourcePrefs } from '../model/BackupPayload';
import {
  MigrationFlag,
  defaultMigrationFlags,
  migrationFlagFromBit,
  migrationFlagToBit
} from '../model/MigrationFlag';

const PREFS_NAME = 'source_prefs';
const KEY_ENABLED = 'enabled_map';
const KEY_PINNED = 'pinned_map';
/** @see TachiyomiSY SourcePreferences.migrationFlags */
const KEY_MIGRATION_FLAGS = 'migration_flags';

interface SourceFlagMap {
  entries: SourceFlagEntry[];
}

interface SourceFlagEntry {
  id: number;
  value: boolean;
}

/**
 * Persists per-source enable and pin state (Phase 5.4).
 */
export class SourcePreferencesRepository {
  private static instance: SourcePreferencesRepository | null = null;
  private prefs: preferences.Preferences | null = null;
  private initPromise: Promise<void> | null = null;
  private enabledMap: Map<number, boolean> = new Map();
  private pinnedMap: Map<number, boolean> = new Map();

  static getInstance(): SourcePreferencesRepository {
    if (SourcePreferencesRepository.instance === null) {
      SourcePreferencesRepository.instance = new SourcePreferencesRepository();
    }
    return SourcePreferencesRepository.instance;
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
    this.enabledMap = await this.loadMap(KEY_ENABLED);
    this.pinnedMap = await this.loadMap(KEY_PINNED);
  }

  applyToSources(sources: Source[]): Source[] {
    const result: Source[] = [];
    for (let i = 0; i < sources.length; i++) {
      const copy = sources[i];
      if (this.enabledMap.has(copy.id)) {
        copy.isEnabled = this.enabledMap.get(copy.id) ?? copy.isEnabled;
      }
      if (this.pinnedMap.has(copy.id)) {
        copy.isPinned = this.pinnedMap.get(copy.id) ?? false;
      }
      result.push(copy);
    }
    return this.sortSources(result);
  }

  sortSources(sources: Source[]): Source[] {
    return sources.slice().sort((a: Source, b: Source) => {
      if (a.isPinned !== b.isPinned) {
        return a.isPinned ? -1 : 1;
      }
      return a.name.localeCompare(b.name);
    });
  }

  async setEnabled(sourceId: number, enabled: boolean): Promise<void> {
    await this.ensureReady();
    this.enabledMap.set(sourceId, enabled);
    await this.saveMap(KEY_ENABLED, this.enabledMap);
  }

  async setPinned(sourceId: number, pinned: boolean): Promise<void> {
    await this.ensureReady();
    this.pinnedMap.set(sourceId, pinned);
    await this.saveMap(KEY_PINNED, this.pinnedMap);
  }

  async setAllEnabled(sourceIds: number[], enabled: boolean): Promise<void> {
    await this.ensureReady();
    for (let i = 0; i < sourceIds.length; i++) {
      this.enabledMap.set(sourceIds[i], enabled);
    }
    await this.saveMap(KEY_ENABLED, this.enabledMap);
  }

  getEnabledSourceIds(sources: Source[]): number[] {
    const ids: number[] = [];
    for (let i = 0; i < sources.length; i++) {
      if (sources[i].isEnabled && sources[i].isInternal) {
        ids.push(sources[i].id);
      }
    }
    return ids;
  }

  private async loadMap(key: string): Promise<Map<number, boolean>> {
    const map = new Map<number, boolean>();
    if (this.prefs === null) {
      return map;
    }
    const raw = await this.prefs.get(key, '') as string;
    if (raw.length === 0) {
      return map;
    }
    try {
      const parsed = JSON.parse(raw) as SourceFlagMap;
      for (let i = 0; i < parsed.entries.length; i++) {
        map.set(parsed.entries[i].id, parsed.entries[i].value);
      }
    } catch (_err) {
      // Ignore corrupt prefs
    }
    return map;
  }

  private async saveMap(key: string, map: Map<number, boolean>): Promise<void> {
    if (this.prefs === null) {
      return;
    }
    const entries: SourceFlagEntry[] = [];
    map.forEach((value: boolean, id: number) => {
      entries.push({ id: id, value: value });
    });
    const payload: SourceFlagMap = { entries: entries };
    await this.prefs.put(key, JSON.stringify(payload));
    await this.prefs.flush();
  }

  async exportSnapshot(): Promise<BackupSourcePrefs> {
    await this.ensureReady();
    const enabled: BackupSourceFlag[] = [];
    this.enabledMap.forEach((value: boolean, id: number) => {
      enabled.push({ id: id, value: value });
    });
    const pinned: BackupSourceFlag[] = [];
    this.pinnedMap.forEach((value: boolean, id: number) => {
      pinned.push({ id: id, value: value });
    });
    return { enabled: enabled, pinned: pinned };
  }

  async importSnapshot(prefs: BackupSourcePrefs): Promise<void> {
    await this.ensureReady();
    this.enabledMap.clear();
    this.pinnedMap.clear();
    for (let i = 0; i < prefs.enabled.length; i++) {
      this.enabledMap.set(prefs.enabled[i].id, prefs.enabled[i].value);
    }
    for (let i = 0; i < prefs.pinned.length; i++) {
      this.pinnedMap.set(prefs.pinned[i].id, prefs.pinned[i].value);
    }
    await this.saveMap(KEY_ENABLED, this.enabledMap);
    await this.saveMap(KEY_PINNED, this.pinnedMap);
  }

  async getMigrationFlags(): Promise<Set<MigrationFlag>> {
    await this.ensureReady();
    const bit = await this.prefs!.get(KEY_MIGRATION_FLAGS, migrationFlagToBit(defaultMigrationFlags())) as number;
    const flags = migrationFlagFromBit(bit);
    return flags.size > 0 ? flags : defaultMigrationFlags();
  }

  async setMigrationFlags(flags: Set<MigrationFlag>): Promise<void> {
    await this.ensureReady();
    await this.prefs!.put(KEY_MIGRATION_FLAGS, migrationFlagToBit(flags));
    await this.prefs!.flush();
  }

  async toggleMigrationFlag(flag: MigrationFlag): Promise<Set<MigrationFlag>> {
    const current = await this.getMigrationFlags();
    if (current.has(flag)) {
      current.delete(flag);
    } else {
      current.add(flag);
    }
    await this.setMigrationFlags(current);
    return current;
  }

  private async ensureReady(): Promise<void> {
    if (this.prefs === null) {
      throw new Error('SourcePreferencesRepository not initialized');
    }
  }
}
