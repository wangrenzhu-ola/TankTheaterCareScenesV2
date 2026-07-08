# TankTheater Care Scenes v2

Native SwiftUI iOS app for beginner aquarists to create, save, compare, and revisit local Care Scenes. This v2 repo keeps the first one-tank care loop free and implements additive Premium for multiple tanks, longer history, export, and extra stage themes.

- Platform: iOS native SwiftUI / Swift
- Locale: English (United States) / en-US
- PM source: `/Users/wangrenzhu/.local/state/app-factory-command-center/agent_gateway/jobs/pm-doc-manual-20260707T154737Z-5docs/PMAgent/product_goal_bundles/goal-001-tanktheater-care-scenes/package_goal_map.md`
- Persistence: local JSON documents + UserDefaults entitlement/privacy choices
- Privacy: local-first, optional AI note cleanup is user-confirmed and never autonomous

## Build

```bash
xcodebuild -project TankTheaterCareScenes.xcodeproj -scheme TankTheaterCareScenes -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.5' build
xcodebuild -project TankTheaterCareScenes.xcodeproj -scheme TankTheaterCareScenes -destination 'platform=iOS Simulator,name=iPhone 17 Pro,OS=26.5' test
```
