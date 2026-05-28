# 念念 · Niannian

> 心里念着的事，到时候提醒你 — Sweet things to remember

面向女性的极简单事提醒 App。iOS 17+ SwiftUI 原生，Daylio 风莫兰迪粉视觉，5 种轻柔音效 + 5 档触感反馈。

**核心哲学：完成即销毁，无回收站。** 勾选 → 花瓣飞起 → 卡片消失 → 数据库立即硬删。没有「已完成」列表，没有累计成就，没有撤销。每天打开心里零负担。

## Stack

- iOS 17.0+ · Swift 5.9 · SwiftUI · SwiftData · Observation
- StoreKit 2 (单 SKU `niannian.lifetime` ¥18 / $2.99，7 天 Keychain 试用)
- UserNotifications · AVFoundation · iCloud Drive (Ubiquitous Container)
- i18n via String Catalog (zh-Hans + en)
- xcodegen 驱动项目生成（`.xcodeproj` git-ignored）

## Quick start

```bash
# 1. 装 xcodegen（首次）
brew install xcodegen

# 2. 生成 Xcode 项目（含 StoreKit scheme 注入）
make generate

# 3. 编译验证
make build         # app target
make test-build    # test target

# 4. 用 Xcode 打开
open Niannian.xcodeproj
```

测试运行需要 iOS Simulator runtime，装好 runtime 后：
```bash
xcodebuild -project Niannian.xcodeproj -scheme Niannian \
  -destination 'platform=iOS Simulator,name=iPhone 16' test
```

## 目录

```
.
├── project.yml                 # xcodegen 配置
├── Makefile                    # generate / build / test-build / clean
├── scripts/postgenerate.sh     # xcodegen 后的 scheme 注入（StoreKit 引用）
├── Niannian/                   # App 源码
│   ├── NiannianApp.swift
│   ├── ContentView.swift
│   ├── Features/{Home,Compose,Settings,Paywall}/
│   ├── Core/{Storage,LunarCalendar,Notifications,Haptics,Sound,Purchase,Backup,Theme}/
│   └── Resources/              # Localizable.xcstrings · Assets.xcassets · Sounds × 5 · PrivacyInfo
├── NiannianTests/              # XCTest（50+ 用例，30+ 农历边界）
├── Niannian.storekit           # StoreKit 沙盒配置
├── AppStoreMetadata/           # ASC 提交 metadata（双语）
│   ├── zh-CN/ · en-US/
│   └── SUBMISSION_CHECKLIST.md
├── docs/
│   ├── design.md               # 完整设计文档
│   ├── implementation-plan.md  # 12-phase 实施计划
│   └── mockup.html             # 5 屏布局预览
└── landing/
    └── privacy.html            # 双语隐私政策（部署到公开 URL 后用于 ASC）
```

## 提审

照 `AppStoreMetadata/SUBMISSION_CHECKLIST.md` 走，含 Archive、ASC 配置、IAP 设置、隐私声明、截图要求等手动步骤。

## License

私有项目，未授权。
