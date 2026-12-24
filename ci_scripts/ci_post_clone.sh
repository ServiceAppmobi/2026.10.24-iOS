#!/bin/sh
set -e

# Resolve CocoaPods dependencies and generate the Pods project referenced by
# iZarzadca.xcworkspace before Xcode Cloud starts the archive action.
cd "$CI_PRIMARY_REPOSITORY_PATH"
pod install --repo-update

# Xcode Cloud's legacy workflow is configured to open iZarzadca.xcworkspace.
# CocoaPods generates ServiceApp.xcworkspace from the current ServiceApp project;
# keep both workspace names available so the existing Xcode Cloud archive can run.
if [ -d "ServiceApp.xcworkspace" ]; then
  mkdir -p "iZarzadca.xcworkspace"
  cp "ServiceApp.xcworkspace/contents.xcworkspacedata" "iZarzadca.xcworkspace/contents.xcworkspacedata"
fi
