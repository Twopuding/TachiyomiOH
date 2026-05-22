# TachiyomiOH

基于 [TachiyomiSY](https://github.com/jobobby04/TachiyomiSY) 的鸿蒙漫画阅读器移植项目。目标平台为 **HarmonyOS 6.1.0（API 23）**，UI 采用 HDS 沉浸光感材质。

## 项目信息

| 项 | 值 |
|---|---|
| 项目名称 | TachiyomiOH |
| 包名 | `com.twopudding.tachiyomioh` |
| 版本 | `0.1.0-alpha` |
| 目标 SDK | HarmonyOS 6.1.0 (API 23) |
| 开发语言 | ArkTS |
| 上游参考 | [jobobby04/TachiyomiSY](https://github.com/jobobby04/TachiyomiSY) |

## 功能概览

### 已实现

- **主导航**：书架 / 最新（含更新）/ 历史 / 浏览 / 更多，五个 Tab（API 23 `HdsTabs` 悬浮底栏）
- **Phase 7（SY 特性）**：最新聚合 Tab、书架动态筛选、继续阅读横幅、条漫自动检测、NSFW 图源筛选、书架追踪筛选
- **HDS 沉浸光感**：`HdsTabs` 悬浮底栏、`HdsNavigation` 标题栏，设备能力检测与材质降级
- **全屏沉浸窗口**：透明状态栏与导航栏
- **深浅色主题**
- **本地持久化**：RelationalStore（`manga` / `chapter` / `history` 表），书架、更新、历史从数据库加载
- **网络与图源**：HTTP 封装、内置图源注册表、图源启用/固定偏好
- **内置图源**
  - [拷贝漫画](https://github.com/LittleSurvival/copymanga-copy20)（`CopyMangaSource`）：热门/最新/分类筛选、搜索范围、题材排行、加入书架
  - [MangaDex](https://mangadex.org/) REST API（`MangaDexSource`）
  - vomic / 包子漫画占位图源（`StubMangaSource`，待后续移植）
  - **本地图源**（`LocalMangaSource`）：`files/manga_local` 或自选目录
- **阅读闭环**：漫画详情、纵向连续滚动阅读器、阅读进度与历史记录
- **浏览增强**：图源分类筛选、保存搜索、跨图源全局搜索
- **书架分类**：`library_category` 表、分类 Chip 筛选、详情页多分类归属
- **图书馆更新检查**：更新 Tab 一键拉取书架漫画新章节
- **章节下载离线**：详情页下载章节、阅读器优先本地缓存、已下载管理页
- **备份恢复**：`.tachibk` JSON 导出/导入、本地自动备份、系统 `EntryBackupAbility` 对接
- **本地图源**：扫描文件夹 / CBZ、内置「本地」图源、目录配置页
- **后台更新检查**：`WorkScheduler` 延迟任务、`LibraryUpdateWorkExtension` 定时拉取书架更新
- **追踪同步**：`manga_sync` 表、MyAnimeList / AniList OAuth（`mihon://` 回调）、详情页绑定、阅读进度同步
- **Phase 8（发布准备）**：完整设置页（阅读/下载/书架/高级/关于）、权限声明、移除演示种子数据、`zh_CN` 资源与 `WebtoonDetector` 单元测试

### 规划中

漫画推荐/图源迁移等 Phase 7 中优先级特性。详见 [开发路线图](#开发路线图)。

## 环境要求

- **DevEco Studio**：支持 HarmonyOS 6.1.0 (API 23) 的版本
- **SDK**：HarmonyOS 6.1.0 (API 23)
- **设备**：HarmonyOS 6.1 及以上真机或模拟器（沉浸光感需 API 23+）

## 构建与运行

1. 使用 DevEco Studio 打开项目根目录
2. 确认 `build-profile.json5` 中 SDK 版本为 `6.1.0(23)`
3. 连接 HarmonyOS 6.1 设备或启动 API 23 模拟器
4. 点击 **Run** 构建并安装 Entry HAP

## 项目结构

```
TachiyomiOH/
├── AppScope/                    # 应用级配置（包名、版本、图标）
├── entry/                       # 主模块（Entry HAP）
│   └── src/main/
│       ├── ets/
│       │   ├── common/          # 常量、材质助手、阅读器偏好
│       │   ├── components/      # 可复用 UI（封面卡片、空状态）
│       │   ├── model/           # 数据模型
│       │   ├── database/        # RelationalStore
│       │   ├── repository/      # 数据仓库与图源偏好
│       │   ├── network/         # HTTP 客户端
│       │   ├── source/          # 图源契约、注册表、内置图源实现
│       │   ├── pages/           # 页面（Tab、详情、阅读器、搜索）
│       │   ├── entryability/    # 应用入口
│       │   └── entrybackupability/
│       ├── resources/           # 主题、文案、路由、媒体资源
│       └── module.json5
├── hvigor/
├── build-profile.json5
└── oh-package.json5
```

## 架构说明

### 分层职责

| 层级 | 目录 | 职责 |
|---|---|---|
| UI | `pages/`、`components/` | Tab 框架、书架、浏览、详情、阅读器、全局搜索 |
| 业务 | `repository/` | 书架 CRUD、图源目录、偏好持久化 |
| 图源 | `source/` | `MangaSource` 契约、`SourceRegistry`、各站 API 实现 |
| 数据 | `database/`、`model/` | RelationalStore 与实体模型 |
| 基础 | `common/`、`network/` | 常量、HDS 助手、HTTP 封装 |

### 页面路由

注册于 `entry/src/main/resources/base/profile/main_pages.json`：

| 页面 | 路径 |
|---|---|
| 主框架 | `pages/Index` |
| 图源浏览 | `pages/browse/SourceBrowsePage` |
| 全局搜索 | `pages/browse/GlobalSearchPage` |
| 漫画详情 | `pages/manga/MangaDetailPage` |
| 阅读器 | `pages/reader/ReaderPage` |
| 已下载 | `pages/downloads/DownloadsPage` |
| 备份恢复 | `pages/backup/BackupPage` |
| 本地图源设置 | `pages/local/LocalSourcePage` |
| 追踪设置 | `pages/track/TrackSettingsPage` |
| 追踪绑定 | `pages/track/TrackBindPage` |
| 阅读器设置 | `pages/settings/ReaderSettingsPage` |
| 下载设置 | `pages/settings/DownloadSettingsPage` |
| 书架设置 | `pages/settings/LibrarySettingsPage` |
| 高级设置 | `pages/settings/AdvancedSettingsPage` |
| 关于 | `pages/settings/AboutPage` |

### 数据库

`MangaDatabase.ets` 使用 RelationalStore，主要表：

| 表 | 用途 |
|---|---|
| `manga` | 书架漫画（含 `url`、`source_id`、未读数、阅读进度等） |
| `chapter` | 章节列表（含 `url`、`source_order`、已读状态） |
| `history` | 阅读历史（供历史 Tab 与继续阅读） |
| `library_category` / `manga_library_category` | 书架分类与多对多归属 |
| `chapter_download` | 已下载章节元数据 |
| `manga_sync` | 追踪服务绑定与进度（MAL / AniList 等） |

### 图源机制

鸿蒙端无法运行 Android Tachiyomi 扩展 APK，采用 **内置图源仓库**（方案 A，见 `ExtensionCatalog.ets`）：

- 图源以 ArkTS 类实现，在 `SourceRegistry` 中注册
- 图源 ID 通过 `SourceIdGenerator` 与上游 `HttpSource.generateId` 对齐，便于备份迁移对照
- 后续可评估远程描述目录（方案 B）或服务端代理（方案 C）

当前内置图源：

| 图源 | 状态 |
|---|---|
| 拷贝漫画 | 完整实现 |
| MangaDex | 完整实现 |
| vomic / 包子漫画 | 占位，待移植 |

## 沉浸光感材质

遵循 HarmonyOS 6.1 HDS 规范：

- 底部导航：`HdsTabs.barFloatingStyle.systemMaterialEffect`
- 页面标题栏：`HdsNavigation.systemMaterialEffect`
- 默认 `ADAPTIVE`；设备支持时升级为 `IMMERSIVE`；不支持时降级为 `SMOOTH`

实现见 `MaterialEffectHelper.ets`、`HdsNavigationHelper.ets`。

参考文档：

- [HarmonyOS 6 底部悬浮导航沉浸光感适配（API 23）](https://harmonyosdev.csdn.net/69f43db754b52172bc711c94.html)
- [HarmonyOS 6 HDS 悬浮页签与沉浸光感适配指南](https://www.infoq.cn/article/A7s1PMzs7zdS72OTgM1V)

## 开发路线图

对照上游 [TachiyomiSY](https://github.com/jobobby04/TachiyomiSY)（基于 Mihon）模块划分，结合鸿蒙端（ArkTS + RelationalStore + HDS）可行性规划。

### 进度总览

| 阶段 | 状态 | 概要 |
|---|---|---|
| Phase 1 | 已完成 | 应用骨架：五 Tab、HDS 沉浸光感、深浅色主题 |
| Phase 2 | 已完成 | RelationalStore 持久化 |
| Phase 3 | 已完成 | HTTP 层、拷贝漫画图源、浏览过滤器（分类/排行/题材） |
| Phase 4 | 已完成 | 详情页、阅读器、阅读进度与历史闭环 |
| Phase 5 | 已完成 | 图源 ID、MangaDex、浏览增强、全局搜索 |
| Phase 6 | 已完成 | 分类、更新、下载、备份、本地图源、后台更新、MAL/AniList 追踪 |
| Phase 7 | 已完成 | Latest Tab、条漫检测、继续阅读、NSFW 筛选、动态书架视图、追踪筛选 |
| Phase 8 | 已完成 | 设置体系、权限、去种子数据、测试与国际化 |

```mermaid
flowchart LR
  P1[Phase 1 骨架] --> P2[Phase 2 数据库]
  P2 --> P3[Phase 3 网络与图源]
  P3 --> P4[Phase 4 详情与阅读器]
  P4 --> P5[Phase 5 图源生态]
  P4 --> P6[Phase 6 Mihon 核心]
  P5 --> P6
  P6 --> P7[Phase 7 SY 特性]
  P7 --> P8[Phase 8 打磨发布]
```

### Phase 6 — Mihon 核心（已完成）

| 模块 | 状态 | 鸿蒙实现 |
|---|---|---|
| 书架分类 | ✅ | `library_category` / `manga_library_category`、书架 Chip、详情页归属 |
| 更新检查 | ✅ | `LibraryUpdateService`、更新 Tab「检查更新」 |
| 更新检查（后台） | ✅ | `LibraryUpdateWorkExtension`、`LibraryUpdateScheduler`（WorkScheduler） |
| 下载离线 | ✅ | `ChapterDownloadService`、详情页下载、阅读器本地页、已下载页 |
| 备份恢复 | ✅ | JSON `.tachibk` 导出/导入、`BackupPage`、`EntryBackupAbility` |
| 本地图源 | ✅ | `LocalMangaSource` 文件夹 + CBZ（zlib 解压）；EPUB 待做 |
| 追踪 | ✅ | `manga_sync` 表、`TrackService`、MAL/AniList OAuth、`TrackSettingsPage`、详情页绑定与阅读同步 |

### Phase 7 — TachiyomiSY 特性（按优先级）

| 模块 | 状态 | 鸿蒙实现 |
|---|---|---|
| Latest 聚合 Tab | ✅ | `LatestPage`、`LatestFeedService`、多图源 `fetchLatest` 合并 |
| 条漫自动检测 | ✅ | `WebtoonDetector`、阅读器全宽模式与菜单切换 |
| 继续阅读强化 | ✅ | 书架顶部横幅 + 历史最近一条进度条 |
| NSFW 筛选 | ✅ | `AppPreferences.hideNsfw`，浏览/最新/搜索生效 |
| 动态分类视图 | ✅ | 书架 Chip：全部 / 未读 / 在读 / 已读完 |
| 追踪筛选 | ✅ | 书架 Chip：追踪·全部 / 已追踪 / 未追踪；已登录时显示 MAL / AniList |

**高优先级（剩余）**：无（Phase 7 高优先级项已完成）

**中优先级**：漫画推荐、图源迁移、合并同漫画、信息编辑、封面分享、标签搜索

**低优先级**：自动滚动、智能背景、批量导入自定义图标、E-H 专属特性（需单独评估合规）

### Phase 8 — 发布准备（已完成）

| 模块 | 状态 | 鸿蒙实现 |
|---|---|---|
| 设置体系 | ✅ | `MorePage` 入口；`ReaderSettingsPage` / `DownloadSettingsPage` / `LibrarySettingsPage` / `AdvancedSettingsPage` / `AboutPage`；`TrackSettingsPage` 保留 |
| 阅读偏好 | ✅ | 屏幕常亮、条漫自动检测、阅读背景色（`ReaderPreferences`） |
| 下载偏好 | ✅ | 仅 Wi‑Fi 下载（`DownloadPreferences` + `NetworkHelper`）、清除全部下载 |
| 书架偏好 | ✅ | 默认动态视图、最新 Tab 聚合图源 |
| 高级 | ✅ | NSFW 过滤、后台更新间隔、本地图源入口、CBZ 解压缓存清理 |
| 权限 | ✅ | `INTERNET`、`GET_NETWORK_INFO`、`KEEP_BACKGROUND_RUNNING` |
| 去种子数据 | ✅ | 移除 `MangaDatabase.seedIfEmpty` 演示漫画 |
| 测试 / i18n | ✅ | `WebtoonDetector.test.ets`；`resources/zh_CN` 文案覆盖 |

### 建议开发顺序

1. Phase 6.1 分类 + 6.2 更新检查
2. Phase 6.3 下载离线
3. Phase 6.5–6.6 备份与追踪
4. Phase 7 按优先级分批
5. Phase 8 设置与发布

## 与上游差异

| 项目 | Android (TachiyomiSY) | HarmonyOS (TachiyomiOH) |
|---|---|---|
| 扩展机制 | APK 动态加载 | 内置图源或自定义分发方案 |
| 数据库 | SQLDelight 完整 schema | RelationalStore，表结构逐步对齐 |
| 阅读器渲染 | SubsamplingScaleImageView | `List` + `Image`，需自行处理大图 |
| 后台任务 | WorkManager | BackgroundTasks / 短时任务 |
| 追踪 OAuth | Custom Tabs / WebView | 鸿蒙 `Web` 或外部浏览器 + Deep Link |

上游关键模块对照（本地路径 `TachiyomiSY`）：

| 模块 | 路径 | 职责 |
|---|---|---|
| `source-api` | `source-api/.../eu/kanade/tachiyomi/source/` | 图源契约 |
| `source-local` | `source-local/.../tachiyomi/source/local/` | 本地漫画 |
| `data` | `data/.../sqldelight/tachiyomi/data/` | SQLite 表定义 |
| `domain` | `domain/.../tachiyomi/domain/` | 业务用例 |
| `app` | `app/.../eu/kanade/tachiyomi/ui/` | UI 层 |

## 许可证

上游 [TachiyomiSY](https://github.com/jobobby04/TachiyomiSY) 采用 [Apache-2.0](https://www.apache.org/licenses/LICENSE-2.0) 许可证。本项目移植代码同样遵循 Apache-2.0。
