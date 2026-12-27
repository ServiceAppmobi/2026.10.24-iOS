# ServiceApp iOS — temporary local development

Repository: https://github.com/ServiceAppmobi/2026.10.24-iOS
Branch for temporary setup: `ops/temporary-local-dev-20261225`

## Requirements on the Mac
- macOS with a compatible Xcode version installed from the Mac App Store.
- Xcode Command Line Tools (`xcode-select --install`).
- CocoaPods (`sudo gem install cocoapods`, or use the existing Ruby/Bundler setup if the Mac already has one).
- Git.

## Clone and install dependencies
```bash
git clone https://github.com/ServiceAppmobi/2026.10.24-iOS.git
cd 2026.10.24-iOS
git fetch origin
git switch ops/temporary-local-dev-20261225
pod install
```

Open **iZarzadca.xcworkspace** (not the .xcodeproj) in Xcode.

## Build for the iOS Simulator (no signing required)
```bash
xcodebuild -version
xcodebuild build \
  -workspace iZarzadca.xcworkspace \
  -scheme iZarzadca \
  -configuration Debug \
  -destination 'generic/platform=iOS Simulator' \
  CODE_SIGNING_ALLOWED=NO
```

For a physical iPhone, select the iZarzadca scheme and the connected device in Xcode. Device installation requires a valid Apple development signing identity and device provisioning. Do not create, rotate, or replace any existing distribution/signing certificates or keys.

## Safety
- Do not commit provisioning profiles, certificates, private keys, API keys, Firebase service secrets, or local configuration files.
- Keep production backend endpoints unchanged unless a separate, explicitly approved test configuration is used.
- This workflow only builds a simulator target; it does not upload to TestFlight or the App Store.
