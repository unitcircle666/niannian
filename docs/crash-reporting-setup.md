# 崩溃上报（Sentry）配置手册

> 给运营/发布者：代码已接好单一 Sentry 崩溃上报（`Niannian/Core/CrashReporting/`）。本手册列出**你需要亲手做的外部配置**。按顺序走完，崩溃日志才会真正上报并能符号化。
>
> 现状：代码留了 **2 处占位**必须替换，否则上报不通、隐私链接打不开。其余为后台配置与上架问卷。

---

## 0. 总览：必做项清单

- [ ] 1. 注册 Sentry、建 iOS 项目，拿 **DSN** → 填进 `CrashReporter.swift`
- [ ] 2. Sentry 后台隐私设置（关 IP 存储、选数据区域）
- [ ] 3. 部署隐私政策落地页，拿公网 URL → 填进 `GuideView.swift`
- [ ] 4. 替换隐私页占位邮箱
- [ ] 5. App Store Connect 隐私问卷：申报 Crash Data
- [ ] 6. 装 sentry-cli、配置 auth token，归档后上传 **dSYM**
- [ ] 7. 真机验证：制造一次测试崩溃，确认 Sentry 后台能看到

---

## 1. 建 Sentry 项目，拿 DSN（必做）

1. 注册 https://sentry.io （免费 Developer 档够用：约 5k errors/月、单用户）。
2. 注册时**选数据区域**：面向欧洲/全球用户、想更稳的 GDPR 合规 → 选 **EU (Europe)**；只在意美区 → US。区域一旦建定不可改。
3. `Create Project` → 平台选 **Apple → iOS**（或 Cocoa）→ 项目名如 `niannian-ios`。
4. 拿 DSN：项目 `Settings → Client Keys (DSN)`，复制那串 `https://<key>@oXXXX.ingest.<region>.sentry.io/<projectId>`。
   - DSN 不是密钥，是公开 ingest 标识，**可以入库提交**。

**填进代码**（第 1 处占位）：

- 文件：`/Users/chances/WebstormProjects/niannian/Niannian/Core/CrashReporting/CrashReporter.swift`
- 第 47 行，把：
  ```swift
  private static let dsn = "https://<<PUBLIC_KEY>>@o<<ORG>>.ingest.sentry.io/<<PROJECT_ID>>"
  ```
  替换为你的真实 DSN，例如：
  ```swift
  private static let dsn = "https://abc123@o456789.ingest.us.sentry.io/1234567"
  ```

---

## 2. Sentry 后台隐私设置（建议必做，与 App 隐私定位一致）

项目 `Settings → Security & Privacy`：

- [ ] **Prevent Storing of IP Addresses** 打开（不存用户 IP）。
- [ ] **Data Scrubber** 保持开启（默认开，自动脱敏疑似敏感字段）。
- [ ] （可选）`Settings → General → Data Retention` 按需调留存天数。

> 代码侧已做数据最小化：`sendDefaultPii=false`、无面包屑、不采性能、绝不带提醒内容。后台再关 IP 存储即双保险。

---

## 3. 部署隐私政策落地页，拿 URL（必做）

1. 把 `/Users/chances/WebstormProjects/niannian/landing/privacy.html` 部署到公网（GitHub Pages / Vercel / 任意静态托管）。该文件已含「崩溃诊断」条款与 Sentry 第三方 SDK 目录。
2. 拿到公网 URL，如 `https://niannian.example.com/privacy.html`。

**填进代码**（第 2 处占位）：

- 文件：`/Users/chances/WebstormProjects/niannian/Niannian/Features/Guide/GuideView.swift`
- 第 13 行，把：
  ```swift
  private static let privacyPolicyURL = URL(string: "https://<<DEPLOYED_PRIVACY_URL>>")!
  ```
  替换为真实 URL：
  ```swift
  private static let privacyPolicyURL = URL(string: "https://niannian.example.com/privacy.html")!
  ```

> 同一 URL 也要填到 App Store Connect 的「隐私政策 URL」字段。

---

## 4. 替换隐私页占位邮箱（必做，原有遗留）

- 文件：`/Users/chances/WebstormProjects/niannian/landing/privacy.html`
- 把两处 `niannian-feedback@dwy.com`（中英联系区）换成真实反馈邮箱，再部署。

---

## 5. App Store Connect 隐私问卷（必做）

App Store Connect → 你的 App → `App 隐私 (App Privacy)` → `Edit`：

不再是「全选 Data Not Collected」。新增一个采集的数据类型：

| 问题 | 选择 |
|---|---|
| 数据类别 | **Diagnostics → Crash Data**（再加一项 **Other Diagnostic Data**）|
| Do you collect this data? | **Yes** |
| Linked to the user's identity? | **No**（Not Linked）|
| Used for tracking? | **No** |
| Purpose（用途）| **App Functionality** |

- 两个数据类型（Crash Data、Other Diagnostic Data）都按上表填。
- 其余所有类别仍保持 **Data Not Collected**。
- 隐私政策 URL 填第 3 步部署得到的 URL。

> 与 `Niannian/Resources/PrivacyInfo.xcprivacy`（已申报这两类、Not Linked、不 tracking）保持一致。提审清单 `AppStoreMetadata/SUBMISSION_CHECKLIST.md` 也已同步更新。

---

## 6. dSYM 上传：让崩溃栈可读（每个发布版本都要做）

不传 dSYM，Sentry 里崩溃只显示一堆内存地址、无法定位到函数/行号。

### 一次性准备

1. 装 sentry-cli：
   ```bash
   brew install getsentry/tools/sentry-cli
   ```
2. 建 Auth Token：sentry.io `Settings → Auth Tokens → Create New Token`，勾选 scope `project:releases` 和 `project:write`。
3. 设环境变量（建议写进你的 shell profile，或每次发布前 export）：
   ```bash
   export SENTRY_ORG="你的org-slug"
   export SENTRY_PROJECT="niannian-ios"
   export SENTRY_AUTH_TOKEN="刚建的token"
   ```

### 每次 Archive 后

1. Xcode → `Product → Archive` 生成 `.xcarchive`。
2. 跑仓库已带的脚本，传 archive 路径（脚本：`scripts/upload_dsyms.sh`）：
   ```bash
   cd /Users/chances/WebstormProjects/niannian
   scripts/upload_dsyms.sh ~/Library/Developer/Xcode/Archives/2026-XX-XX/Niannian\ XX-XX.xcarchive
   ```
   （也可直接传 archive 里的 `dSYMs` 目录。）
3. 看到 `Uploaded N debug information files` 即成功。

> 进阶可选：把上传挂成 Xcode Run Script build phase 自动化，本期未做（YAGNI）。手动跑脚本即可。

---

## 7. 真机验证（上线前做一次）

1. 完成第 1、3 步（DSN + URL 已填真值），真机 Run 一次。
2. 首启走完引导（会看到「继续即代表你同意隐私政策」提示，可点开）→ 即触发同意，Sentry 初始化。
3. 临时在某按钮塞一行 `fatalError("sentry test")` 制造崩溃，跑一次让它崩。
4. **重开 App**（Sentry 崩溃在下次启动上报）。
5. 去 Sentry 后台 `Issues`，几分钟内应看到这条崩溃。验证完删掉测试崩溃代码。
6. 顺手验证开关：`设置 → 诊断 → 发送崩溃诊断` 默认开、可关；关掉重启后不再初始化。

---

## 8. 行为说明（已在代码中固化，无需配置）

- **默认开**：开关默认打开，但**首启必须先走完引导（= 同意隐私政策）才会初始化** Sentry。
- **用户可关**：`设置 → 诊断` 关闭后，下次启动不再上报（本次运行不强制热停用）。
- **数据最小化**：只上报 OS 版本、机型、App 版本、崩溃调用栈；`sendDefaultPii=false`、无面包屑、不采性能；**绝不上报提醒标题/备注/日期**。
- **覆盖范围**：单一 Sentry。海外用户上报正常；国内用户因 sentry.io 海外链路可能欠采样——同一份代码的崩溃多由海外用户兜底上报（已知并接受的取舍，见设计文档）。

---

## 9. 待填占位自检（改完跑一次确认无残留）

```bash
cd /Users/chances/WebstormProjects/niannian
grep -rn "<<PUBLIC_KEY>>\|<<DEPLOYED_PRIVACY_URL>>" Niannian
```
应**无输出**。还有输出说明 DSN 或隐私 URL 没填。

---

参考：设计 `docs/superpowers/specs/2026-05-31-crash-reporting-integration-design.md` · 计划 `docs/superpowers/plans/2026-05-31-crash-reporting-sentry.md`。
