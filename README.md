# TachiyomiOH

基于 [TachiyomiSY](https://github.com/jobobby04/TachiyomiSY) 的鸿蒙漫画阅读器移植项目。目标平台 **HarmonyOS 6.1.0（API 23）**，UI 采用 HDS 沉浸光感材质。

> **1:1 状态（2026-05-24）**：Mihon 核心阅读闭环已可用；SY 高优先级特性（Latest、迁移、推荐、编辑信息等）已落地，但**全项目尚未 1:1**。逐文件对照见 **[docs/UPSTREAM_MAPPING.md](docs/UPSTREAM_MAPPING.md)**。

**最近更新（2026-05-29）**

- 阅读器：鸿蒙图片超分（`ReaderMangaImage`：`Image.interpolation(High)` + `autoResize(false)`），`ReaderSettingsPage` 开关默认开启
- 高级设置：安全项为**全屏防窥屏**（`setWindowPrivacyMode`）与隐藏通知内容；不设应用内应用锁（由系统锁屏/生物识别负责）
- 最新 / 更新：有缓存时切换 Tab 不自动刷新；双击底部「最新」或下拉松手刷新（`refreshOffset` 64vp，防误触）；图源筛选修复「本地」随其他开关误变关
- UI：「最新」页「最新 / 更新」切换移至标题栏右上角（排序按钮左侧，HDS `TextStyleMode.NORMAL` 胶囊菜单项）
- UI：二级界面（`router` 栈页）采用 HDS 标准实心 `page_background` + `ADAPTIVE` 标题栏；一级 Tab 仍保留 IMMERSIVE 渐变标题栏
- 拷贝漫画：对齐 [copymanga-copy20](https://github.com/LittleSurvival/copymanga-copy20) **v1.4.80**（API 域名、分辨率、App 版本头、登录搜索、简繁标题、章末吐槽、隐藏默认章节组、元数据/页序）；设置页 `CopyMangaSettingsPage`、登录页 `CopyMangaLoginPage`
- 拷贝漫画：设置中选定的 API 域名（含热辣 `mapi.hotmanga*`）会严格用于请求，不再在启动时重置为拷贝专线、也不再自动回退到其他域名

## 项目信息

| 项 | 值 |
|---|---|
| 项目名称 | TachiyomiOH |
| 包名 | `com.twopudding.tachiyomioh` |
| 版本 | `0.1.0-alpha` |
| 目标 SDK | HarmonyOS 6.1.0 (API 23) |
| 开发语言 | ArkTS |
| 上游参考 | [jobobby04/TachiyomiSY](https://github.com/jobobby04/TachiyomiSY) |
| 上游本地路径 | `D:/Project/TachiyomiSY`（与仓库同级 clone） |

## 移植状态图例

| 符号 | 含义 |
|------|------|
| ✅ | 与上游 1:1 或平台等价 |
| ⚠️ | 已实现，逻辑/范围为子集 |
| ❌ | 未实现 |
| 🔌 | 有意平台差异 |

## 功能总览

### ✅ 已完成（核心 + 路线图 Phase 1–8）

| 领域 | 能力 |
|------|------|
| 应用骨架 | 五 Tab（书架 / 最新+更新 / 历史 / 浏览 / 更多）、HDS 沉浸光感、深浅色主题 |
| 数据 | RelationalStore：`manga`、`chapter`、`history`、`library_category`、`chapter_download`、`manga_sync`、`saved_search`、`merged`（schema v9，`manga.notes`） |
| 图源 | 内置拷贝漫画、MangaDex、本地图源（文件夹 + CBZ + EPUB）、vomic+、包子漫画+；图源 ID 与上游 `HttpSource` 对齐 |
| 阅读 | 详情页、纵向阅读器、进度与历史、条漫自动检测、鸿蒙图片超分（可关） |
| 书架 | 分类 Chip、动态视图（全部/未读/在读/已完）、追踪筛选、继续阅读横幅、简单搜索（标题/作者/绘者/标签） |
| 浏览 | 图源浏览、保存搜索、全局搜索、标签 Chip 搜索（详情/图源/全局） |
| 更新 | 更新 Tab 检查、后台 `WorkScheduler` 定时拉取 |
| 下载 | 章节下载、阅读器优先本地、已下载管理页 |
| 备份 | JSON `.tachibk` 导出/导入、自动备份、`EntryBackupAbility` |
| 追踪 | MyAnimeList / AniList OAuth（`mihon://`）、Kitsu 账号登录、绑定与阅读同步 |
| SY 特性 | Latest 聚合、NSFW 筛选、编辑信息（`og*` + `edits.json` overlay）、封面分享（Share Kit）、追踪推荐（MAL/AniList/MangaDex）、图源迁移（`MigrationFlag` + 共存/迁移）、标签搜索、**合并同漫画**（`merged` 表 + 章节去重）、**书架搜索引擎**（`LibrarySearchEngine`） |

### ⚠️ 部分实现（有上游对应，未 1:1）

| 模块 | 差距摘要 |
|------|----------|
| 拷贝漫画 | 吐槽为文本页（上游为位图页）；无插件内版本自动更新 |
| 图源迁移 | 无增强追踪 `migrateTrack`；无深度搜索/隐藏未匹配等配置项 |
| 合并漫画 | 无智能搜索合并入口；章节排序模式子集（无「最多章节/最高话数」UI）；书架未隐藏子条目 |
| 社区推荐 | MAL/AniList + MangaDex Similar/Related；无 MangaUpdates、子屏浏览 |
| 阅读器 | 横向翻页、预加载、自动滚动、鸿蒙图片超分已实现；无智能背景、高级缩放、HiAI 端侧 3x 超分 |
| 追踪 | MAL/AniList/Kitsu；无 Shikimori/Bangumi/MU 等 |
| 设置 | 5 个子页 vs 上游 10+ 分类屏；**高级**内嵌安全（应用锁/隐私界面），无独立「安全」入口 |
| 防窥 | 全屏防窥 `setWindowPrivacyMode` 开关；无应用内应用锁（依赖系统） |
| 备份 | JSON，与上游 Protobuf 不互通；无合并/元数据字段 |
| 下载 | 无下载队列 UI / 通知 |

### ❌ 未实现（上游有，OH 无）

EH/ExHentai 内置 · 扩展 APK 生态 · Shikimori/Bangumi/MU/Komga/Kavita/Suwayomi/MdList · 智能搜索/元数据/批量添加 · 云同步（SyncYomi/GDrive）· 阅读统计 · 书架拖拽排序 · `feed_saved_search`

### 🔌 平台边界（不视为遗漏）

| 项目 | Android (SY) | HarmonyOS (OH) |
|------|--------------|----------------|
| 扩展 | APK 动态加载 | 内置 `SourceRegistry`（方案 A） |
| 备份格式 | Protobuf (+gzip) | JSON `.tachibk` |
| 阅读器渲染 | SubsamplingScaleImageView | `List` + `Image` |
| 后台任务 | WorkManager | `WorkScheduler` / BackgroundTasks |
| OAuth | Custom Tabs | `Web` + Deep Link |
| 封面分享 | Share Intent + Coil | Share Kit |

EH 等合规敏感特性见 [Phase 9](#phase-9--sy-深度特性待移植)；扩展 APK 机制本身不做 1:1（见 `.cursor/skills/TachiyomiSY-port/OVERRIDE.md`）。

## 环境要求

- **DevEco Studio**：支持 HarmonyOS 6.1.0 (API 23)
- **SDK**：HarmonyOS 6.1.0 (API 23)
- **设备**：HarmonyOS 6.1+ 真机或模拟器（沉浸光感需 API 23+）

## 构建与运行

1. 使用 DevEco Studio 打开项目根目录
2. 确认 `build-profile.json5` 中 SDK 为 `6.1.0(23)`
3. 连接设备或启动 API 23 模拟器
4. 点击 **Run** 构建并安装 Entry HAP

## 项目结构

```
TachiyomiOH/
├── AppScope/
├── docs/
│   └── UPSTREAM_MAPPING.md    # SY ↔ OH 逐文件对照表
├── entry/src/main/
│   ├── ets/
│   │   ├── common/            # 偏好、HDS、工具
│   │   ├── components/
│   │   ├── model/
│   │   ├── database/          # MangaDatabase.ets
│   │   ├── repository/
│   │   ├── service/
│   │   ├── backup/ · download/ · track/ · network/
│   │   ├── source/            # 内置图源
│   │   ├── pages/
│   │   ├── entryability/
│   │   └── entrybackupability/
│   └── resources/
├── hvigor/
└── build-profile.json5
```

### 分层职责

| 层级 | 目录 | 职责 |
|------|------|------|
| UI | `pages/`、`components/` | Tab、详情、阅读器、设置 |
| 业务 | `repository/`、`service/` | 书架、图源、迁移、推荐、更新、书架搜索 |
| 图源 | `source/` | `MangaSource`、注册表、站点实现 |
| 数据 | `database/`、`model/` | RelationalStore |
| 基础 | `common/`、`network/` | 常量、HTTP、HDS、安全偏好（`SecurityPreferences`） |

### 页面路由

注册于 `entry/src/main/resources/base/profile/main_pages.json`：

| 页面 | 路径 |
|------|------|
| 主框架 | `pages/Index` |
| 图源浏览 / 全局搜索 | `pages/browse/SourceBrowsePage`、`GlobalSearchPage` |
| 漫画 | `pages/manga/MangaDetailPage`、`MangaEditInfoPage`、`MangaRecommendsPage`、`MergeSourcePickPage`、`MergeSearchPage`、`MergedMangaSettingsPage` |
| 迁移 | `pages/migration/MigrateSourceListPage` 等 |
| 阅读器 | `pages/reader/ReaderPage` |
| 已下载 / 备份 / 本地图源 | `pages/downloads/DownloadsPage`、`backup/BackupPage`、`local/LocalSourcePage` |
| 追踪 / 设置 | `pages/track/*`、`pages/settings/*` |

Tab 子页（书架、最新、历史、浏览、更多）由 `Index.ets` 内嵌，不单独注册路由。

## 数据库

`MangaDatabase.ets`，schema **v9**：

| 表 | 用途 |
|----|------|
| `manga` | 书架漫画（含 `artist`、`url`、`source_id`、`notes` 等） |
| `chapter` | 章节与阅读状态 |
| `history` | 阅读历史 |
| `library_category` / `manga_library_category` | 分类 |
| `chapter_download` | 已下载章节 |
| `manga_sync` | 追踪绑定 |
| `saved_search` | 图源保存搜索 |
| `merged` | 合并漫画成员与设置 |

上游有而 OH 暂无：`feed_saved_search`、`extension_repos`、`excluded_scanlators`、EH/元数据相关表。详见 [docs/UPSTREAM_MAPPING.md §13](docs/UPSTREAM_MAPPING.md#13-数据库-sqldelight--relationalstore)。

## 图源

| 图源 | 状态 |
|------|------|
| 拷贝漫画 | ⚠️ 对照 copymanga-copy20 v1.4.80；吐槽为文本展示 |
| MangaDex | ✅ 完整 |
| 本地 | ✅ 文件夹 + CBZ + EPUB |
| vomic+ | ✅ `VomicSource`（API + 3DES 页图） |
| 包子漫画+ | ✅ `BaoziSource`（baozimh 镜像 HTML） |

图源 ID：`SourceIdGenerator` / `SourceIds` 与上游一致，便于备份字段对照。

## 沉浸光感材质

- 底栏：`HdsTabs.barFloatingStyle.systemMaterialEffect`
- 标题栏：`HdsNavigation.systemMaterialEffect`
- 实现：`MaterialEffectHelper.ets`、`HdsNavigationHelper.ets`

## 开发路线图

### 进度总览

| 阶段 | 状态 | 概要 |
|------|------|------|
| Phase 1–5 | ✅ | 骨架、数据库、网络图源、阅读闭环、MangaDex/全局搜索 |
| Phase 6 | ✅ | 分类、更新、下载、备份、本地图源、MAL/AniList |
| Phase 7 | ✅ | Latest、条漫、继续阅读、NSFW/追踪筛选、迁移/推荐/编辑/标签搜索 |
| Phase 8 | ✅ | 设置体系、权限、测试与 `zh_CN` |
| **Phase 9** | ⏳ | SY 深度特性与 1:1 补齐（见下） |

```mermaid
flowchart LR
  P1[Phase 1-5 核心] --> P6[Phase 6 Mihon]
  P6 --> P7[Phase 7 SY]
  P7 --> P8[Phase 8 发布准备]
  P8 --> P9[Phase 9 1:1 补齐]
```

### Phase 9 — SY 深度特性（待移植）

按建议优先级：

| 优先级 | 模块 | 上游入口 | 目标 OH 落点 |
|--------|------|----------|--------------|
| P0 | 合并同漫画 | `merged.sq`、`ui/manga/merged/` | ✅ `merged` 表、`MangaMergeService`、`MergedChapterService`、合并/设置页 |
| P0 | 迁移标志位 | `MigrateMangaUseCase`、`MigrateMangaDialog` | ✅ `MigrationFlag`、`MangaMigrationService`、迁移对话框/默认配置 |
| P1 | 编辑信息 overlay | `domain/.../Manga.kt`、`EditMangaDialog` | ✅ `Manga.ets`（`og*`）、`CustomMangaRepository`、`MangaEditInfoPage` |
| P1 | 书架搜索引擎 | `exh/search/SearchEngine.kt` | ✅ `LibrarySearchEngine.ets`、`LibraryPage` |
| P2 | MangaDex 推荐 | `MangaDexSimilarPagingSource` | ✅ `MangaDexApi` + `RecommendationService` |
| P2 | 其余追踪器 | `data/track/*` | ✅ Kitsu（`KitsuTracker`）；其余待移植 |
| P2 | 阅读器增强 | `SettingsReaderScreen` 偏好 | ✅ 横向翻页、预加载、自动滚动 |
| P3 | vomic / 包子 | 对应扩展 | ✅ `source/vomic/`、`source/baozi/` |
| P3 | 本地 EPUB | `source-local/.../EpubFile.kt` | ✅ `LocalEpubHelper.ets` |
| 评估 | EH/ExHentai | `exh/**`、`EHentai.kt` | 合规后单独立项 |

### 近期变更（2026-05-24）

- **P3 vomic+ / 包子漫画+**：移植 keiyoushi `vomic`、`baozimanhua` 扩展为内置图源（`VomicSource`、`BaoziSource`），替换 `StubMangaSource`
- **P3 本地 EPUB**：`LocalEpubHelper` 解析 spine/xhtml 图片；根目录与文件夹内 `.epub` 均可阅读
- **P2 MangaDex 推荐**：`api.similarmanga.com` + MangaDex `/relation`，详情页推荐区展示
- **P2 Kitsu 追踪**：账号密码登录、搜索绑定、阅读进度同步
- **P2 阅读器增强**：`pref_default_reading_mode_key` 横向 Swiper、 `eh_preload_size` 预加载、`eh_util_autoscroll_interval` 自动滚动
- **P1 编辑信息 overlay**：`og*` 字段语义、`CustomMangaRepository`（`edits.json`）、编辑页仅写自定义层并显示图源占位提示、重置信息/标签
- **P1 书架搜索引擎**：移植 `SearchEngine.parseQuery` + `LibraryScreenModel.filterManga`（排除、命名空间、标签别名、`id:`、追踪状态）
- **P0 合并同漫画**：`merged` 表（schema v9）、`SourceIds.MERGED`、`MangaMergeService` / `MergedChapterService`、详情页合并入口、合并设置页、阅读器合并章节列表
- 图源迁移 1:1 补齐：`MigrationFlag`（章节/分类/封面/笔记/删下载）、迁移前选项对话框、共存 vs 迁移、默认迁移配置（`migration_flags` 偏好）
- 数据库 v8：`manga.notes`
- 完成 SY 中优先级：编辑信息、封面分享、追踪推荐、图源迁移、标签搜索
- 数据库 v7：`manga.artist`
- 新增 [docs/UPSTREAM_MAPPING.md](docs/UPSTREAM_MAPPING.md) 逐文件对照表

## 上游模块索引

| Gradle 模块 | 上游路径 | 鸿蒙落点 |
|-------------|----------|----------|
| `app` UI | `app/.../ui/` | `pages/` |
| `app` data | `app/.../data/` | `repository/`、`backup/`、`download/`、`track/` |
| `data` | `data/.../sqldelight/` | `database/MangaDatabase.ets` |
| `domain` | `domain/.../` | `repository/`、`service/` |
| `source-api` | `source-api/.../` | `source/MangaSource.ets` |
| `source-local` | `source-local/.../` | `source/local/` |
| SY `exh` | `app/.../exh/` | 部分在 `service/`、`common/`；大部分待移植 |

完整文件级对照：**[docs/UPSTREAM_MAPPING.md](docs/UPSTREAM_MAPPING.md)**

## 许可证

上游 [TachiyomiSY](https://github.com/jobobby04/TachiyomiSY) 采用 [Apache-2.0](https://www.apache.org/licenses/LICENSE-2.0)。本项目移植代码同样遵循 Apache-2.0。
