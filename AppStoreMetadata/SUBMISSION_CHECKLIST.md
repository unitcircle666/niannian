# 念念 App Store 提审清单

> 路径均相对仓库根目录 `niannian/`。代码侧的签名 / bundle id / StoreKit 已在 `project.yml` 配好，无需重配。

## 0. 前置硬门槛（先做，有延迟）

1. **Apple Developer Program 付费会员**（$99/年）。免费 Apple ID 无法上架。
2. **Paid Applications 协议 + 银行 + 税务**：App Store Connect → Business（Agreements, Tax, and Banking）签 Paid Apps 协议、填银行账户、填税务表（个人填 W-8BEN）。
   - 状态必须变 Active，否则内购永远 `Missing Metadata`，带内购的版本**无法提交**。这一步有审核延迟，最先做。

## 1. Apple 后台配置（浏览器）

### App ID
- developer.apple.com → Certificates, IDs & Profiles → Identifiers → +
- App IDs → App → **Explicit** → Bundle ID 填 `com.dwy.niannian`（与 `project.yml` 一致）

### 新建 App 记录
- App Store Connect → Apps → + New App
- 平台 iOS、名称「念念 / Niannian」（按 locale 切换）、主语言 简体中文、Bundle ID 选 `com.dwy.niannian`、SKU 例 `niannian-001`

### 内购（与 `Niannian.storekit` 逐字一致）
- In-App Purchases → + → 类型 **Non-Consumable**
- Product ID：`niannian.lifetime`（错一个字符线上读不到商品）
- Reference Name：`Niannian Lifetime Unlock`
- 定价：$2.99 档（CN 价在 ASC 价格矩阵里自动对应，按需调）
- 本地化：
  - zh-Hans 名「念念 永久解锁」/ 描述「解锁全部主题色与提示音」
  - en-US 名「Niannian Lifetime」/ 描述「Unlock all themes and sounds」
- 传一张内购审核截图（展示付费墙界面）

### App 信息
- 副标题：取 `AppStoreMetadata/{zh-CN,en-US}/subtitle.txt`
- 分类：Productivity
- 年龄分级：4+

### 隐私
- 隐私政策 URL：先把 `landing/privacy.html` 部署到公网（GitHub Pages / Vercel 等），URL 填这里
  - 部署前替换占位邮箱 `niannian-feedback@dwy.com`（`landing/privacy.html:53,80`）为真实反馈邮箱
- App 隐私问卷：除「崩溃诊断」外其余全选 **Data Not Collected**。**Crash Data + Other Diagnostic Data** 申报为 **Not Linked to identity、Not used for tracking、用途 App Functionality**，数据处理方 Functional Software（Sentry）。崩溃上报默认开、设置可关、首启同意后才启用
- 隐私清单 `Niannian/Resources/PrivacyInfo.xcprivacy` 随二进制自动上传，无需手动操作

### 定价与区域
- Free + App 内购买
- 选择上架区域（CN + US + 其他按需）

### 版本信息（每 locale）
- 描述：`AppStoreMetadata/{zh-CN,en-US}/description.txt`
- 关键词：`AppStoreMetadata/{zh-CN,en-US}/keywords.txt`
- 更新说明：`AppStoreMetadata/{zh-CN,en-US}/whats-new.txt`

### 截图
- iPhone：6.9"（1320×2868，iPhone 16 Pro Max）或 6.7"（1290×2796）至少一组，每组 ≥ 1 张（建议 3–5 张）
  - Apple 已不再要求 6.5" / 5.5"；提供 6.9"/6.7" 其一即可适配全机型
- 取景参考 `docs/mockup.html`；从真机或装好 runtime 的模拟器截图

### 审核备注（Review Information → Notes）
> 本 App 无登录、无需测试账号。
> 内购 `niannian.lifetime` 可用 Apple 沙盒账户购买；试用首启时间本地存 Keychain（7 天）。

### 提交
- Submit for Review，发布方式选「人工审核通过后手动发布」

## 2. Xcode Archive + 上传

1. `make generate`（确保 scheme + StoreKit 引用正确）
2. 打开 `Niannian.xcodeproj`，选「Any iOS Device (arm64)」
3. Product → Archive（若失败，Xcode Settings → Platforms 装 iOS 设备组件）
4. Distribute App → App Store Connect → Upload
5. 等 App Store Connect 处理（约 10–60 分钟）

> 签名：`project.yml` 已配 `DEVELOPMENT_TEAM: 74D4NB9V5Q` + `CODE_SIGN_STYLE: Automatic`，Automatic 会自动管分发证书，通常无需手动建证书 / Profile。

## 3. 上线前资产收尾

- **AppIcon**：`Niannian/Resources/Assets.xcassets/AppIcon.appiconset/icon-1024.png`（1024×1024，无 alpha、无圆角）。由 `scripts/generate_icon.py` 生成，调设计改脚本常量后重跑。
- **提示音**：`Niannian/Resources/Sounds/{ding,bell,drop,piano,celebrate}.caf`，`scripts/generate_sounds.py` 纯 Python 合成、无版权问题。替换外部素材时保持这 5 个文件名不变。
- **插画**：`Niannian/Resources/Illustrations/` 当前为空；空状态郁金香由 SwiftUI 绘制，真实 SVG/PNG 插画为 v1.1 选配。
- **隐私页邮箱**：`landing/privacy.html` 的占位邮箱替换为真实邮箱（见上）。

## 4. 代码侧自检

- `make build` 通过
- `make test-build` 通过
- `grep -rn "TODO" Niannian/ --include="*.swift"` 无遗留 v1 TODO
- `grep -rn "localhost\|127.0.0.1\|http://" Niannian/ --include="*.swift"` 无调试 URL 泄漏

## 5. 本地 QA 前装模拟器 runtime

开发机若无 iOS 模拟器 runtime：
- Xcode → Settings → Platforms → 装最新 iOS（≥ 17.0）Simulator runtime，或终端 `xcodebuild -downloadPlatform iOS`
- 再跑全部测试：`make test-build && xcodebuild -project Niannian.xcodeproj -scheme Niannian -destination 'platform=iOS Simulator,name=iPhone 16' test`
