/**
 * Phase 5.3 — Built-in source distribution model for HarmonyOS.
 *
 * TachiyomiSY loads Android extension APKs dynamically; HarmonyOS cannot run them.
 * TachiyomiOH uses a **builtin source repository** (方案 A) shipped with the app:
 *
 * - Sources are ArkTS classes registered in {@link SourceRegistry}.
 * - IDs align with upstream {@link SourceIdGenerator} for backup compatibility.
 * - Updates require an app release (simple, auditable).
 *
 * Future options (not implemented):
 * - 方案 B: Remote JSON/TS descriptor catalog with sandboxed execution.
 * - 方案 C: Self-hosted proxy API running extension logic server-side.
 *
 * @see README Phase 5.3
 */
export class ExtensionCatalog {
  static readonly DISTRIBUTION_MODEL: string = 'builtin_repository';
  static readonly BUILTIN_REPO_LABEL: string = 'TachiyomiOH Built-in Sources';

  /** Placeholder for a future trusted remote catalog URL (方案 B). */
  static readonly REMOTE_CATALOG_URL: string = '';

  static isRemoteCatalogEnabled(): boolean {
    return ExtensionCatalog.REMOTE_CATALOG_URL.length > 0;
  }
}
