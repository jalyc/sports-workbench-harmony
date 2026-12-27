# 运动工作台 · HarmonyOS 原生客户端

100% 原生 ArkTS / ArkUI（Stage 模型，无 WebView）实现的运动工作台客户端，面向 **HarmonyOS 26.0.1（API 26）**。

## 与网页端的数据关系

| 项目 | 说明 |
|---|---|
| 后端 API | `https://sp.lyc.fan`（`entry/src/main/ets/common/Constants.ets` 中 `API_BASE_URL`） |
| 数据库 | 与网页端**同一套 SQLite 数据库**，不另建库、不本地缓存业务数据 |
| 登录态 | `/api/auth/login` 返回 token，持久化到 preferences，每次请求带 `X-Admin-Token` |
| 图片 | 头像、装备图、退役照、活动照片、赛事证书/奖牌全部读写服务器 `/api/*/image` 同源接口 |
| 权威体重 | 与网页端 §261/§262/§263 对称的前端过滤层，隐藏 13 条错位残留与 12-21/12-22 体重 |
| 配置 | 配色模板、导航排序/改名、PB 规则、总览模块开关、AI/通知配置均实时读取服务器 |

**双端同步链路完全独立**：
- 网页端源码：`/workspace/sports-workbench-app` → `git push origin main`（Gitee）→ WebHook → `https://sp.lyc.fan`
- 鸿蒙端源码：本仓库 → `git push origin main`（GitHub `jalyc/sports-workbench-harmony`）

在网页端后台或 App 后台任一处修改配置/数据，另一端刷新即生效。

## 工程结构

```
AppScope/app.json5                  应用全局配置（bundleName: com.lyc.sportswb）
build-profile.json5                 compatibleSdkVersion 26.0.1 / runtimeOS HarmonyOS
hvigor/hvigor-config.json5          Hvigor 构建配置（modelVersion 6.0.1）
hvigorfile.ts                       工程级构建脚本
entry/src/main/module.json5         EntryAbility + INTERNET 权限
entry/src/main/resources/           图标、字符串、颜色、main_pages
entry/src/main/ets/
  entryability/EntryAbility.ets     入口 Ability，初始化会话持久化
  pages/Index.ets                   主容器：登录门禁 + 动态 Tabs + 覆盖层 + 下拉刷新
  common/
    Constants.ets                   API 地址、权威体重白名单、5 套配色、导航默认项
    JsonUtil.ets                    严格类型 JSON 安全取值
    Format.ets                      时长/配速/距离/日期/自然日过滤
    Theme.ets                       配色与自动深色
    PlanParser.ets                  三段式训练描述解析 + 非三段式兜底
  data/
    ApiClient.ets                   统一 HTTP（GET/POST/PUT/DELETE/ArrayBuffer）
    SessionStore.ets                preferences 持久化 token/用户/主题
    Models.ets                      强类型数据模型
    DataRepository.ets              数据仓 + 权威体重过滤
    ImageService.ets                鉴权图片 PixelMap 缓存 + 相册选图 base64 上传
    FileService.ets                 Excel 导出到文件选择器
  components/
    CommonComponents.ets            SectionTitle/KpiCell/TagChip/AuthImage/ConfirmSheet
    AiCard.ets                      AI 解读卡（同源 /api/ai/*）
    charts/Charts.ets               原生 Canvas 柱状图/折线图/热力日历
  views/
    LoginView.ets                   登录 / 首次初始化
    OverviewView.ets                运动总览（模块开关/排序、hero、KPI、月报、装备）
    AnalysisView.ets                运动分析（PB、8 周趋势、热力图、AI）
    LoadView.ets                    负荷分析（CTL/ATL/TSB、强度/RPE、AI）
    PlansView.ets                   训练计划（增删改、排课、Excel 导出、赛事管理）
    SyncView.ets                    数据同步中心
    HealthView.ets                  健康数据（体重、HRV、睡眠、步数、明细）
    GearView.ets                    装备（图片上传、寿命、PB、退役照、双向同步）
    RacesView.ets                   赛事（KPI、纪念墙、证书上传、成绩识别）
    AdminView.ets                   后台设置（5 大分组、配色、PB 规则、用户管理）
    ActivityDetailView.ets          活动详情（分段配速、照片、赛事标记、装备、AI）
    PlanDetailView.ets              训练计划详情弹窗（三段式 + 移动端滚动）
    ReportDialogs.ets               月报/年报弹窗
```

## 本地编译与真机调试

1. 安装 **DevEco Studio 26.0.1 Release**（仅支持 Windows 10/11 或 macOS；Linux 沙盒无法运行 IDE 与编译器）。
2. 打开本仓库根目录，等待 ohpm 依赖同步完成。
3. 检查 `File > Project Structure > Project`：`compatibleSdkVersion` 为 `26.0.1`，`hvigor/hvigor-config.json5` 与 `oh-package.json5` 的 `modelVersion` 为 `6.0.1`；若出现「核心配置已被修改」提示，点 **立即同步** 让 IDE 自动补齐依赖。
4. 登录华为开发者账号，`File > Project Structure > Signing Configs` 勾选 **Automatically generate signature**。
5. 连接 HarmonyOS 26 真机（或 26.0.1 模拟器），点击运行安装 `.hap`。
6. 首次打开填写 `admin` 与密码登录；若服务器尚未初始化，走「创建并进入」流程。

命令行构建（已配置 `DEVECO_SDK_HOME` 时）：

```bash
hvigorw assembleHap --no-daemon
```

## 上架前需确认

- **应用市场审核**：需华为开发者账号、软件著作权、隐私政策；申请 `ohos.permission.INTERNET` 已被声明。
- **网络安全**：仅访问 `https://sp.lyc.fan`，需确保该域名 HTTPS 证书有效且备案正常。
- **本地存储**：仅保存会话 token、用户名与主题偏好，不保存业务数据，符合「与网页端同一数据库」口径。

## 后续开发约定

- 在此仓库根目录直接改动并 `git push origin main` 同步到 GitHub。
- 网页端改动仍按 `PROJECT_RULES.md` 发布 SOP 走 Gitee 链路，两者互不影响。
- 若后端新增接口，先在 `data/Models.ets` 与 `data/DataRepository.ets` 补模型与取数方法，再在对应 `views/*.ets` 接入。
