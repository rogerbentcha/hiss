# Hisse iOS

Native SwiftUI port of the web app (iOS 26+, Liquid Glass). Same logic and the same JSON shape as the web app's localStorage, saved in UserDefaults.

```bash
xcodegen generate   # after adding or removing files (project.yml is the source)
open Hisse.xcodeproj
```

Tests: `xcodebuild -scheme Hisse -destination 'platform=iOS Simulator,name=iPhone 18 Pro' test`
