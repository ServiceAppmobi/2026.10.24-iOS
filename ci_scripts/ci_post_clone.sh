#!/bin/sh
set -e

# Resolve CocoaPods dependencies and generate the Pods project referenced by
# iZarzadca.xcworkspace before Xcode Cloud starts the archive action.
cd "$CI_PRIMARY_REPOSITORY_PATH"
pod install --repo-update
