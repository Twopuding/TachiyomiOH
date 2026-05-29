# TachiyomiSY → TachiyomiOH 逐文件对照表

上游本地路径：`D:/Project/TachiyomiSY`（[jobobby04/TachiyomiSY](https://github.com/jobobby04/TachiyomiSY)）  
鸿蒙实现路径：`entry/src/main/ets/`（相对仓库根）

**图例**

| 符号 | 含义 |
|------|------|
| ✅ | 1:1 或平台等价实现，行为对齐 |
| ⚠️ | 已实现，但逻辑/字段/范围为上游子集 |
| ❌ | 未实现 |
| 🔌 | 有意平台差异（见 README「平台边界」） |
| ➖ | 上游存在，OH 无对应文件（待移植或不做） |

**审计日期**：2026-05-24

---

## 1. 应用入口与系统

| 状态 | 上游 (TachiyomiSY) | 鸿蒙 (TachiyomiOH) | 说明 |
|------|-------------------|-------------------|------|
| ⚠️ | `ui/main/MainActivity.kt` | `entryability/EntryAbility.ets` | Stage 模型入口；Deep Link `mihon://` 追踪回调 |
| ⚠️ | `ui/home/HomeScreen.kt` | `pages/Index.ets` | 五 Tab 壳层；OH 用 `HdsTabs` 非 Compose |
| 🔌 | `ui/deeplink/DeepLinkScreen.kt` | `EntryAbility` 内路由 | 平台 Deep Link 机制不同 |
| ➖ | `ui/security/UnlockActivity.kt` | — | 生物识别应用锁未移植 |
| ➖ | `ui/more/OnboardingScreen.kt` | — | 首次引导未移植 |
| ➖ | `ui/more/NewUpdateScreen.kt` | — | 应用更新提示未移植 |
| ✅ | `ui/base/*`（部分） | `common/SystemBarHelper.ets`、`SafeAreaInsets.ets` | 状态栏/安全区 |
| 🔌 | — | `common/MaterialEffectHelper.ets`、`HdsNavigationHelper.ets` | 鸿蒙 HDS 沉浸光感（OH 独有） |

---

## 2. 主导航 Tab

| 状态 | 上游 | 鸿蒙 | 说明 |
|------|------|------|------|
| ⚠️ | `ui/library/LibraryTab.kt`、`LibraryScreenModel.kt` | `pages/library/LibraryPage.ets` | 书架；搜索为子串匹配，非 `SearchEngine` |
| ⚠️ | `ui/updates/UpdatesTab.kt`、`UpdatesScreenModel.kt` | `pages/updates/UpdatesContent.ets` | 嵌入 Latest Tab，非独立 Tab |
| ⚠️ | `ui/browse/feed/FeedTab.kt` | `pages/latest/LatestPage.ets` | Latest 聚合；图源可选，逻辑简化 |
| ✅ | `ui/history/HistoryTab.kt` | `pages/history/HistoryPage.ets` | 阅读历史 |
| ⚠️ | `ui/browse/BrowseTab.kt` | `pages/browse/BrowsePage.ets` | 图源列表；无 Extensions 子 Tab 完整能力 |
| ⚠️ | `ui/more/MoreTab.kt` | `pages/more/MorePage.ets` | 设置入口子集 |

---

## 3. 浏览与搜索

| 状态 | 上游 | 鸿蒙 | 说明 |
|------|------|------|------|
| ⚠️ | `ui/browse/source/browse/BrowseSourceScreen.kt` | `pages/browse/SourceBrowsePage.ets` | 含 `searchGenre`、保存搜索 |
| ✅ | `ui/browse/source/globalsearch/GlobalSearchScreen.kt` | `pages/browse/GlobalSearchPage.ets` | 跨图源搜索 |
| ➖ | `ui/browse/source/feed/SourceFeedScreen.kt` | — | 单图源 Feed 页未单独实现 |
| ➖ | `ui/browse/extension/ExtensionsTab.kt`、`ExtensionDetailsScreen.kt` | `source/ExtensionCatalog.ets`（说明文案） | 无 APK 扩展安装 |
| ➖ | `ui/browse/extension/SourcePreferencesScreen.kt` | — | 扩展偏好页未移植 |
| ➖ | `ui/category/sources/SourceCategoryScreen.kt` | — | 用户自定义图源分类未移植 |
| ⚠️ | `exh/search/SearchEngine.kt` 等 | `pages/library/LibraryPage.ets`（filter） | 书架高级搜索引擎未移植 |

---

## 4. 图源迁移

| 状态 | 上游 | 鸿蒙 | 说明 |
|------|------|------|------|
| ⚠️ | `ui/browse/migration/sources/MigrateSourceTab.kt` | `pages/migration/MigrateSourceListPage.ets` | |
| ⚠️ | `ui/browse/migration/manga/MigrateMangaScreen.kt` | `pages/migration/MigrateMangaListPage.ets` | |
| ⚠️ | `ui/browse/migration/search/MigrateSearchScreen.kt` | `pages/migration/MigrateSearchPage.ets` | |
| ⚠️ | `mihon/domain/migration/usecases/MigrateMangaUseCase.kt` | `service/MangaMigrationService.ets` | 无 `MigrationFlag`、自定义封面/笔记/删下载 |
| ➖ | `mihon/feature/migration/dialog/MigrateMangaDialog.kt` | — | 迁移选项对话框 |
| ➖ | `mihon/feature/migration/config/MigrationConfigScreen*.kt` | — | 迁移全局配置 |
| ➖ | `mihon/feature/migration/list/MigrationListScreen*.kt` | — | 批量迁移列表 UI |

---

## 5. 漫画详情与编辑

| 状态 | 上游 | 鸿蒙 | 说明 |
|------|------|------|------|
| ⚠️ | `ui/manga/MangaScreen.kt`、`MangaScreenModel.kt` | `pages/manga/MangaDetailPage.ets` | 详情+章节+下载+追踪 |
| ⚠️ | `ui/manga/EditMangaDialog.kt` | `pages/manga/MangaEditInfoPage.ets` | 无 `ogTitle`/custom overlay |
| ⚠️ | `ui/manga/MangaCoverScreenModel.kt`（分享） | `common/CoverShareHelper.ets` | Share Kit；无保存到相册 |
| ⚠️ | `exh/recs/RecommendsScreen.kt` | `pages/manga/MangaRecommendsPage.ets` | 仅 MAL/AniList |
| ➖ | `exh/recs/BrowseRecommendsScreen.kt` | — | 推荐子列表 |
| ➖ | `ui/manga/MangaNotesScreen.kt` | — | 漫画笔记 |
| ➖ | `ui/manga/merged/*` | — | 合并漫画 UI |
| ➖ | `ui/manga/track/TrackInfoDialog.kt` | `pages/track/TrackBindPage.ets`（部分） | 追踪对话框能力子集 |

---

## 6. 阅读器

| 状态 | 上游 | 鸿蒙 | 说明 |
|------|------|------|------|
| ⚠️ | `ui/reader/ReaderActivity.kt`、`ReaderViewModel.kt` | `pages/reader/ReaderPage.ets` | 纵向 List+Image |
| ➖ | `ui/reader/viewer/pager/*`（~15 文件） | — | 翻页模式 LTR/RTL |
| ➖ | `ui/reader/viewer/webtoon/*`（~12 文件） | `ReaderPage` 内 webtoon 开关 | 无独立 WebtoonViewer |
| ➖ | `ui/reader/setting/ReaderPreferences.kt`（完整） | `common/ReaderPreferences.ets` | 缺 preload/autoscroll/zoom 等 |
| ⚠️ | `exh/util/MangaType.kt` | `common/WebtoonDetector.ets` | 条漫自动检测 |
| ➖ | `ui/reader/viewer/*Navigation.kt` | — | 点击区域导航 |

---

## 7. 下载

| 状态 | 上游 | 鸿蒙 | 说明 |
|------|------|------|------|
| ⚠️ | `data/download/DownloadManager.kt` | `download/ChapterDownloadService.ets` | 核心下载 |
| ⚠️ | `data/download/DownloadProvider.kt` | `download/DownloadStorage.ets` | 路径布局 |
| ➖ | `data/download/DownloadStore.kt`、`DownloadJob.kt` | — | 队列持久化/通知 |
| ➖ | `ui/download/DownloadQueueScreen.kt` | `pages/downloads/DownloadsPage.ets` | OH 为已下载列表，非队列 |

---

## 8. 备份与同步

| 状态 | 上游 | 鸿蒙 | 说明 |
|------|------|------|------|
| 🔌 | `data/backup/create/BackupCreator.kt` | `backup/BackupService.ets` | JSON vs Protobuf |
| 🔌 | `data/backup/models/Backup.kt` | `model/BackupPayload.ets` | 字段子集 |
| ➖ | `data/backup/models/BackupMergedMangaReference.kt` | — | 合并漫画备份 |
| ➖ | `data/backup/models/BackupFlatMetadata.kt` | — | 元数据备份 |
| ➖ | `data/sync/SyncManager.kt` | — | SyncYomi / GDrive |
| ⚠️ | Android `BackupRestoreService` | `entrybackupability/EntryBackupAbility.ets` | 系统备份能力对接 |

---

## 9. 图书馆更新

| 状态 | 上游 | 鸿蒙 | 说明 |
|------|------|------|------|
| ⚠️ | `domain` + Worker 更新用例 | `service/LibraryUpdateService.ets` | 拉取新章节 |
| 🔌 | `LibraryUpdateWorker`（WorkManager） | `service/LibraryUpdateScheduler.ets`、`entryability/LibraryUpdateWorkExtension.ets` | 后台任务机制 |

---

## 10. 追踪 (Track)

| 状态 | 上游 | 鸿蒙 | 说明 |
|------|------|------|------|
| ⚠️ | `data/track/myanimelist/MyAnimeList.kt` | `track/MalTracker.ets` | |
| ⚠️ | `data/track/anilist/Anilist.kt` | `track/AnilistTracker.ets` | |
| ⚠️ | `data/track/TrackerManager.kt` | `track/TrackService.ets` | 仅注册 MAL+AniList |
| ⚠️ | OAuth 活动 | `track/PkceUtil.ets`、`pages/track/TrackSettingsPage.ets` | `mihon://` 回调 |
| ⚠️ | 绑定 UI | `pages/track/TrackBindPage.ets` | |
| ➖ | `data/track/kitsu/*` | — | |
| ➖ | `data/track/shikimori/*` | — | |
| ➖ | `data/track/bangumi/*` | — | |
| ➖ | `data/track/mangaupdates/*` | — | |
| ➖ | `data/track/komga/*`、`kavita/*`、`suwayomi/*` | — | Enhanced 追踪 |
| ➖ | `data/track/mdlist/MdList.kt` | — | SY 专属 MdList |

---

## 11. 社区推荐 (exh/recs)

| 状态 | 上游 | 鸿蒙 | 说明 |
|------|------|------|------|
| ⚠️ | `exh/recs/sources/AniListPagingSource.kt` | `service/RecommendationService.ets` | |
| ⚠️ | `exh/recs/sources/MyAnimeListPagingSource.kt` | 同上 | |
| ➖ | `exh/md/similar/MangaDexSimilarPagingSource.kt` | — | MangaDex 相似推荐 |
| ➖ | `exh/recs/sources/MangaUpdatesPagingSource.kt` | — | |
| ➖ | `exh/recs/batch/*` | — | 批量推荐搜索 |

---

## 12. 设置 (presentation/more/settings)

| 状态 | 上游 | 鸿蒙 | 说明 |
|------|------|------|------|
| ➖ | `SettingsMainScreen.kt` | `pages/more/MorePage.ets` | 分类入口子集 |
| ➖ | `SettingsAppearanceScreen.kt` | — | 主题/语言 |
| ⚠️ | `SettingsLibraryScreen.kt` | `pages/settings/LibrarySettingsPage.ets` | 部分偏好 |
| ⚠️ | `SettingsReaderScreen.kt` | `pages/settings/ReaderSettingsPage.ets` | 3 项 vs 数十项 |
| ⚠️ | `SettingsDownloadScreen.kt` | `pages/settings/DownloadSettingsPage.ets` | |
| ⚠️ | `SettingsTrackingScreen.kt` | `pages/track/TrackSettingsPage.ets` | 2 追踪器 |
| ➖ | `SettingsBrowseScreen.kt` | — | |
| ⚠️ | `SettingsDataScreen.kt`、`CreateBackupScreen.kt` | `pages/backup/BackupPage.ets` | 无云同步 |
| ➖ | `SettingsSecurityScreen.kt` | — | |
| ➖ | `SettingsEhScreen.kt` | — | EH 设置 |
| ➖ | `SettingsMangadexScreen.kt` | — | MD 专属设置 |
| ⚠️ | `SettingsAdvancedScreen.kt` | `pages/settings/AdvancedSettingsPage.ets` | NSFW/后台更新等 |
| ✅ | `AboutScreen.kt` | `pages/settings/AboutPage.ets` | |
| ➖ | `screen/debug/*` | — | 调试页 |

---

## 13. 数据库 (SQLDelight → RelationalStore)

| 状态 | 上游 `.sq` | 鸿蒙 | 说明 |
|------|-----------|------|------|
| ⚠️ | `mangas.sq` | `database/MangaDatabase.ets` + `model/Manga.ets` | 列子集；v7 含 `artist` |
| ⚠️ | `chapters.sq` | `model/Chapter.ets` | |
| ✅ | `history.sq` | `model/History.ets` | |
| ⚠️ | `categories.sq`、`mangas_categories.sq` | `model/LibraryCategory.ets` | |
| ✅ | `manga_sync.sq` | `model/MangaTrack.ets` | |
| ✅ | `saved_search.sq` | `model/SavedSearch.ets` | |
| ➖ | `feed_saved_search.sq` | — | Latest Feed 保存搜索 |
| ➖ | `merged.sq` | — | 合并漫画 |
| ➖ | `extension_repos.sq` | — | |
| ➖ | `excluded_scanlators.sq` | — | |
| ➖ | `eh_favorites.sq`、`eh.sq` | — | |
| ➖ | `search_metadata.sq`、`search_tags.sq`、`search_titles.sq` | — | 元数据搜索 |
| ➖ | `sources.sq` | — | 扩展 stub 表 |
| ➖ | `view/libraryView.sq` 等 | — | 用查询拼装替代 |

---

## 14. 领域模型与仓库

| 状态 | 上游 | 鸿蒙 | 说明 |
|------|------|------|------|
| ⚠️ | `domain/manga/model/Manga.kt`（ogTitle 等） | `model/Manga.ets` | 无 custom overlay |
| ⚠️ | `domain` 各 interactor | `repository/MangaRepository.ets` | 门面聚合 |
| ⚠️ | `SourceManager` + 扩展 | `repository/SourceCatalogService.ets` | 内置图源 |
| ✅ | 图源启用/固定偏好 | `repository/SourcePreferencesRepository.ets` | |
| ✅ | 本地目录偏好 | `repository/LocalSourceRepository.ets` | |

---

## 15. 图源契约与注册

| 状态 | 上游 | 鸿蒙 | 说明 |
|------|------|------|------|
| ⚠️ | `source-api/.../HttpSource.kt` | `source/MangaSource.ets` | 契约简化 |
| ✅ | `HttpSource.generateId` | `source/SourceIdGenerator.ets` | ID 对齐 |
| ✅ | `exh/source/SourceIds.kt` | `source/SourceIds.ets` | |
| ⚠️ | `ExtensionManager` + APK | `source/SourceRegistry.ets`、`ExtensionCatalog.ets` | 🔌 内置方案 A |
| ⚠️ | 拷贝漫画扩展 | `source/copymanga/*`、`CopyMangaPreferencesRepository`、`CopyMangaSettingsPage`、`CopyMangaLoginPage` | v1.4.80 插件项已移植；章末吐槽为文本页非位图 |
| ⚠️ | MangaDex 扩展 | `source/mangadex/*`（3 文件） | |
| ⚠️ | `source-local/LocalSource.kt` | `source/local/*`（5 文件） | 无 EPUB |
| ❌ | vomic / 包子扩展 | `source/StubMangaSource.ets` | 占位 |
| ➖ | `source/online/all/EHentai.kt` | — | 合规评估后待定 |
| ➖ | `source/online/all/MergedSource.kt` | — | |
| ➖ | NHentai、Pururin 等内置 | — | |

---

## 16. SY 专属 exh 模块（摘要）

| 状态 | 上游包 | 鸿蒙 | 说明 |
|------|--------|------|------|
| ➖ | `exh/ui/smartsearch/*` | — | 智能搜索 |
| ➖ | `exh/ui/metadata/*` | — | 元数据增强视图 |
| ➖ | `exh/ui/batchadd/*` | — | 批量加书架 |
| ➖ | `exh/ui/login/EhLoginActivity.kt` | — | EH 登录 |
| ➖ | `exh/uconfig/*` | — | EH 配置 |
| ⚠️ | `exh/util/LewdMangaChecker.kt` | `AppPreferences.hideNsfw` | NSFW 过滤简化 |
| ➖ | `exh/smartsearch/SmartLibrarySearchEngine.kt` | — | 书架智能搜索 |

---

## 17. 其他上游 UI

| 状态 | 上游 | 鸿蒙 | 说明 |
|------|------|------|------|
| ➖ | `ui/stats/StatsScreen.kt` | — | 阅读统计 |
| ➖ | `mihon/feature/upcoming/*` | — | 即将发布日历 |
| ➖ | `ui/webview/WebViewScreen.kt` | — | 应用内浏览器 |
| ➖ | `ui/category/CategoryScreen.kt` | `LibraryPage` 内分类 CRUD | 部分合并 |

---

## 18. 鸿蒙已实现文件索引（无上游单文件对应）

| 鸿蒙文件 | 职责 |
|----------|------|
| `common/AppConstants.ets` | DB 版本、常量 |
| `common/AppPreferences.ets` | 应用级偏好 |
| `common/GenreTagHelper.ets` | 标签解析/搜索计划 |
| `common/ClipboardHelper.ets` | 剪贴板 |
| `common/NetworkHelper.ets` | Wi‑Fi 检测 |
| `common/PageContentInsets.ets` | 页面边距 |
| `components/*.ets` | 封面卡片、空状态、设置行 |
| `model/GenreSearchPlan.ets` | 标签搜索参数 |
| `model/SourceLibraryCount.ets` | 迁移列表计数 |
| `service/LatestFeedService.ets` | Latest 聚合 |
| `network/HttpClient.ets` | HTTP 封装 |

---

## 19. 测试

| 状态 | 上游 | 鸿蒙 | 说明 |
|------|------|------|------|
| ➖ | Android instrumented / unit | `entry/src/test/WebtoonDetector.test.ets` | 2 个有效单测 |
| ➖ | — | `GenreTagHelper.test.ets` | |
| ➖ | — | `LocalUnit.test.ets`、`Ability.test.ets` | 脚手架占位 |

---

## 20. 统计摘要

| 类别 | 数量（约） |
|------|-----------|
| OH 已实现 `.ets` 文件 | **89** |
| 对照表行（含分组） | **120+** |
| ✅ 对齐或等价 | ~25 |
| ⚠️ 部分实现 | ~35 |
| ❌ / ➖ 未实现 | ~60 |

**结论**：Mihon 核心阅读闭环与 Phase 6–8 路线图内 SY 特性已基本覆盖；**全项目 1:1 未达成**。最大缺口：合并漫画、`exh` 搜索引擎、EH 体系、扩展 APK、完整追踪器与 Protobuf 备份互操作。

维护说明：移植新模块时请更新本表对应行，并在代码中加 `@see TachiyomiSY <路径>`。
