# TachiyomiSY → TachiyomiOH 模块映射

上游根目录：`D:/Project/TachiyomiSY`  
鸿蒙根目录：`entry/src/main/ets/`（TachiyomiOH 仓库内）

**逐文件对照表（含状态 ✅/⚠️/❌/🔌）**：仓库根 [`docs/UPSTREAM_MAPPING.md`](../../../docs/UPSTREAM_MAPPING.md)

## Gradle 模块 → 鸿蒙目录

| 上游模块 | 上游路径（Kotlin / 资源） | 鸿蒙路径 | 说明 |
|----------|---------------------------|----------|------|
| `source-api` | `source-api/src/commonMain/kotlin/eu/kanade/tachiyomi/source/` | `source/MangaSource.ets`、`source/SourceRegistry.ets` | 图源契约、`HttpSource` ID |
| `source-api` (exh) | `source-api/.../exh/` | `source/` 内 SY 专属逻辑（按需） | Enhanced / metadata 图源 |
| `source-local` | `source-local/src/*/kotlin/tachiyomi/source/local/` | `source/local/` | 本地文件夹 / CBZ |
| `data` | `data/src/commonMain/sqldelight/tachiyomi/data/*.sq` | `database/MangaDatabase.ets`、`model/*.ets` | 表结构以 `.sq` 为准 |
| `domain` | `domain/src/commonMain/kotlin/tachiyomi/domain/` | `repository/`、`service/` | 用例 → Repository / Service |
| `app` UI | `app/src/main/java/eu/kanade/tachiyomi/ui/` | `pages/`、`components/` | 按 feature 子包映射 |
| `app` data | `app/src/main/java/eu/kanade/tachiyomi/data/` | `repository/`、`backup/`、`download/` | 备份、下载、偏好 |
| `app` track | `app/src/main/java/eu/kanade/tachiyomi/data/track/` | `track/` | MAL / AniList 等 |
| 内置扩展 | `app/src/main/assets/`、`lib/...` 或远程扩展 | `source/copymanga/`、`source/mangadex/`、`StubMangaSource.ets` | 无 APK 动态加载 |

## UI feature 对照

| SY `ui/` 包 | 鸿蒙页面 / 组件 |
|-------------|-----------------|
| `main/` | `pages/Index.ets` |
| `library/` | `pages/library/LibraryPage.ets` |
| `updates/` | `pages/updates/UpdatesContent.ets` |
| `history/` | `pages/history/HistoryPage.ets` |
| `browse/` | `pages/browse/BrowsePage.ets`、`SourceBrowsePage.ets`、`GlobalSearchPage.ets` |
| `latest/`（SY 特性） | `pages/latest/LatestPage.ets`、`service/LatestFeedService.ets` |
| `manga/` | `pages/manga/MangaDetailPage.ets` |
| `reader/` | `pages/reader/ReaderPage.ets` |
| `more/` | `pages/more/MorePage.ets` |
| `more/settings/` | `pages/settings/*Page.ets` |
| `download/` | `pages/downloads/DownloadsPage.ets`、`download/` |
| `backup/` | `pages/backup/BackupPage.ets`、`backup/BackupService.ets` |
| `local/` | `pages/local/LocalSourcePage.ets` |
| `track/` | `pages/track/TrackSettingsPage.ets`、`TrackBindPage.ets` |

## 数据表对照（SQLDelight → RelationalStore）

| 上游 `.sq` | 鸿蒙 |
|------------|------|
| `manga.sq` | `model/Manga.ets` + `MangaDatabase` `manga` 表 |
| `chapter.sq` | `model/Chapter.ets` + `chapter` 表 |
| `history.sq` | `model/History.ets` + `history` 表 |
| `categories.sq` / `manga_category.sq` | `model/LibraryCategory.ets` + `library_category` / `manga_library_category` |
| `manga_sync.sq` | `model/MangaTrack.ets` + `manga_sync` 表 |
| `download_queue.sq` 等 | `model/ChapterDownload.ets` + `chapter_download` 表 |

移植新表或列时：**先读上游 `.sq` 与 migration**，再在 `MangaDatabase.ets` 对齐列名与语义。

## 图源与扩展

| 概念 | SY | OH |
|------|----|----|
| 扩展安装 | APK + `ExtensionManager` | `ExtensionCatalog.ets` 方案 A（内置） |
| 图源 ID | `HttpSource.generateId` | `SourceIdGenerator.ets` |
| 固定 ID | `exh/source/SourceIds.kt` 等 | `SourceIds.ets` |
| 注册 | 扩展 manifest | `SourceRegistry.ets` |

移植新图源：对照 SY 扩展或 `source-api` 实现类，在 `source/<name>/` 新增 ArkTS 并在 `SourceRegistry` 注册；ID 必须与上游一致以便备份迁移。

## 后台与系统

| SY | OH |
|----|-----|
| `LibraryUpdateWorker` / WorkManager | `LibraryUpdateWorkExtension.ets`、`LibraryUpdateScheduler.ets` |
| `BackupRestoreService` | `backup/BackupService.ets`、`EntryBackupAbility.ets` |
| Android 权限 | `module.json5` `requestPermissions` |

## 查找技巧

1. **类名搜索**：在 `D:/Project/TachiyomiSY` 对 SY 类名 `Grep`，再在 OH 对职责相近文件名 `Grep`。
2. **字符串 key**：SY `strings.xml` / 偏好名 → OH `resources/base/element/string.json` 或 `*Preferences.ets`。
3. **已有 @see**：OH 内搜索 `TachiyomiSY`、`aligned with`、`@see` 获取已建立的对照。
4. **路线图**：README「开发路线图」Phase 表标注已实现模块，避免重复造轮子。

## 已知 intentional 差异（非移植遗漏）

| 项 | 说明 |
|----|------|
| 备份格式 | OH 使用 JSON `.tachibk`，非上游 protobuf |
| 扩展生态 | 无法加载 Tachiyomi 扩展 APK；需内置或后续方案 B/C |
| 阅读器大图 | 无 SubsamplingScaleImageView；自行分页/缩放 |
| E-H 等合规敏感特性 | README Phase 7 低优先级，需单独评估 |

其余功能默认仍须 1:1 对照 SY 实现。
