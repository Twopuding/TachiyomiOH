# TachiyomiOH 项目 — HarmonyProject-API 覆盖说明

供 **HarmonyProject-API** skill 在 TachiyomiOH 仓库内开发时优先遵循。

## API 上限（固定）

| 项 | 值 |
|----|-----|
| **API N** | **23** |
| SDK 字符串 | **6.1.0(23)** |
| 运行时 | HarmonyOS Stage 模型 |
| 配置来源 | `build-profile.json5`：`compatibleSdkVersion` / `targetSdkVersion` = `6.1.0(23)`；README 与项目信息表一致 |

**禁止**引入 API 24+ 的 Kit、装饰器或权限，除非用户明确要求并同步修改 `build-profile.json5` 与 README。

## 本项目已验证的 Kit（API 23）

开发时优先复用仓库内已有 import 模式：

| Kit | 典型用途 |
|-----|----------|
| `@kit.AbilityKit` | `common.UIAbilityContext`、`UIAbility`、`Want`、`bundleManager` |
| `@kit.ArkUI` | `window`、`SymbolGlyphModifier` |
| `@kit.ArkData` | `preferences`、`relationalStore` |
| `@kit.CoreFileKit` | `fileIo`、`picker`、`fileUri`、`BackupExtensionAbility` |
| `@kit.NetworkKit` | `http`、`connection` |
| `@kit.ArkTS` | `util`（Base64 等，追踪 PKCE） |
| `@kit.PerformanceAnalysisKit` | `hilog` |
| `@kit.BasicServicesKit` | `deviceInfo`、`BusinessError`、`zlib`（CBZ 解压） |
| `@kit.UIDesignKit` | `HdsTabs`、`HdsNavigation`、`hdsMaterial` |
| `@kit.BackgroundTasksKit` | `workScheduler`、`WorkSchedulerExtensionAbility` |

新增能力前先 `grep` 仓库是否已有同类 Kit 用法。

## 项目特有 API 陷阱

- **AppStorage**：全局单例，勿 `import { AppStorage } from '@kit.ArkUI'`；见 `SafeAreaInsets.ets`。
- **HDS 沉浸光感**：`HdsTabs.barFloatingStyle.systemMaterialEffect`、`HdsNavigation.systemMaterialEffect` 需 API 23；降级逻辑见 `MaterialEffectHelper.ets`。
- **路由**：页面注册于 `main_pages.json`，导航模式与现有 `pages/` 一致，勿引入未在 API 23 文档中的路由 API。
- **图源**：内置 ArkTS 图源（`MangaSource`），勿照搬 Android Tachiyomi 扩展或高版本 WebView/JS 引擎 API。
- **数据库**：`relationalStore`（`MangaDatabase.ets`），表结构变更须兼容已有备份 `.tachibk` 格式。
- **后台更新**：`LibraryUpdateWorkExtension` + `workScheduler`；权限见 `module.json5`（`KEEP_BACKGROUND_RUNNING` 等）。
- **追踪 OAuth**：`TrackService` 使用 `Want` / Deep Link（`mihon://`）；勿使用仅 API 24+ 的认证 Kit。
- **本地图源**：`zlib` 解压 CBZ（`LocalArchiveHelper.ets`）；EPUB 尚未实现，勿引入未验证的文档 Kit。

## 官方文档（编写前必查）

实现新功能或引入新 Kit 前，按 skill 正文查阅（并过滤 **API 23**）：

- [API 参考总览](https://developer.huawei.com/consumer/cn/doc/harmonyos-references/development-intro-api)
- [最佳实践概览](https://developer.huawei.com/consumer/cn/doc/best-practices/bpta-best-practices-overview)
- [应用开发指南](https://developer.huawei.com/consumer/cn/doc/harmonyos-guides/application-dev-guide)
- [示例代码](https://developer.huawei.com/consumer/cn/samples/)

HDS 适配可参考 README 中列出的社区文章（仍须满足 API 23）。

## 文案一致性

README、代码注释、会话回复中的版本须写：**HarmonyOS 6.1.0 (API 23)**，与 `README.md` 项目信息表一致。
