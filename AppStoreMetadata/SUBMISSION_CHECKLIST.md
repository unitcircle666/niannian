# 念念 App Store Submission Checklist

## Manual steps (CANNOT be automated)

### Xcode Archive + Upload
1. Open `ios-swift/Niannian.xcodeproj` in Xcode
2. (If first time after pulling) `make generate` from ios-swift/ to ensure scheme + StoreKit reference are correct
3. Select "Any iOS Device (arm64)" as build target
4. Product → Archive (will fail if iOS device platform isn't installed — install via Xcode Settings → Platforms)
5. Distribute App → App Store Connect → Upload
6. Wait for processing in App Store Connect (~10–60 min)

### App Store Connect (browser)
1. Visit https://appstoreconnect.apple.com → Apps → + New App
2. Fill:
   - Name: 念念 / Niannian (toggle per locale)
   - Primary Language: 简体中文
   - Bundle ID: com.dwy.niannian (must match)
   - SKU: niannian-001
3. Pricing: Free + In-App Purchase
4. In-App Purchase: Add `niannian.lifetime`
   - Type: Non-Consumable
   - Reference Name: Niannian Lifetime Unlock
   - Price Tier: 5 (¥18 CN / $2.99 US)
   - Display Name: zh "念念 永久解锁" / en "Niannian Lifetime"
   - Description: zh "解锁全部主题色与提示音" / en "Unlock all themes and sounds"
5. App Information:
   - Subtitle: from `AppStoreMetadata/{locale}/subtitle.txt`
   - Category: Productivity
   - Age Rating: 4+
6. Privacy:
   - Privacy Policy URL: deploy `landing/niannian/privacy.html` to a public URL first, paste here
   - Data Collection: select "Data Not Collected"
7. App Privacy Manifest: automatic (uploaded with binary; see `Resources/PrivacyInfo.xcprivacy`)
8. Pricing & Availability: choose territories (CN + US + others)
9. Version Info (per locale):
   - Description: from `AppStoreMetadata/{locale}/description.txt`
   - Keywords: from `AppStoreMetadata/{locale}/keywords.txt`
   - What's New in This Version: from `AppStoreMetadata/{locale}/whats-new.txt`
10. Screenshots: 5 × 6.7" (1290×2796) + 5 × 6.5" (1242×2688)
    - For MVP, screenshot from real device (Photos app on iPhone 15 Pro Max simulator if runtime installed, else physical device)
    - Use the mockup HTML (`docs/superpowers/specs/niannian-mockup.html`) as composition reference
11. Sandbox testing notes (Review Information → Notes):
    > 本 App 不需要测试账号（无登录）。
    > In-App Purchase `niannian.lifetime` 可通过 Apple 的沙盒账户购买，本地存储 7 天试用首启时间到 Keychain。
12. Submit for Review with "manual release after approval".

### iOS Simulator runtime (for local QA before submission)
The dev machine doesn't have an iOS simulator runtime installed. Install before final QA:
- Open Xcode → Settings → Platforms → Get latest iOS (≥ 17.0) Simulator runtime
- OR: `xcodebuild -downloadPlatform iOS` from terminal
- Then run all tests: `make test-build && xcodebuild -project Niannian.xcodeproj -scheme Niannian -destination 'platform=iOS Simulator,name=iPhone 15 Pro Max' test`

### Asset replacement before launch
The MVP ships with these PLACEHOLDER assets:
- `Resources/AppIcon/icon-1024.png` — pink solid + "念" character (designer should replace)
- `Resources/Sounds/{ding,bell,drop,piano,celebrate}.caf` — Apple Pop.aiff variants (user has real sounds queued, replace + commit)
- `Resources/Illustrations/` — currently empty; the Daylio-style tulip illustration is rendered via the 🌷 emoji in EmptyStateView. Real SVG/PNG illustrations are nice-to-have for v1.1.
- Privacy policy email: `niannian-feedback@dwy.com` is a placeholder — replace in both `landing/niannian/privacy.html` AND any other reference.

### Code-only sanity
- `make build` succeeds
- `make test-build` succeeds
- `grep -rn "TODO" ios-swift/Niannian/ --include="*.swift"` shows no TODOs left for v1
- `grep -rn "localhost\|127.0.0.1\|http://" ios-swift/Niannian/ --include="*.swift"` shows none (no debug URLs leaked)
