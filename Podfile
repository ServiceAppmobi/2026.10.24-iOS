project 'ServiceApp.xcodeproj'
use_frameworks! :linkage => :static
platform :ios, '16.0'
inhibit_all_warnings!

target 'iZarzadca' do
  pod 'Alamofire', '~> 5.9'
  pod 'SwiftyJSON', '~> 5.0'
  pod 'KeychainSwift', '~> 24.0'
  pod 'DropDown', '~> 2.3'
  pod 'DZNEmptyDataSet'
  pod 'KMPlaceholderTextView', '~> 1.4'
  pod 'DGCharts', '~> 5.1'
  pod 'GoogleMaps', '~> 9.0'
  pod 'GooglePlaces', '~> 9.0'
  pod 'StripePaymentSheet', '~> 24.0'
  pod 'FirebaseCore', '~> 11.0'
  pod 'FirebaseCrashlytics', '~> 11.0'
  pod 'FirebaseAnalytics', '~> 11.0'
  pod 'NewRelicAgent'
end

post_install do |installer|
  installer.pods_project.targets.each do |target|
    target.build_configurations.each do |config|
      config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '16.0'
      config.build_settings['SWIFT_VERSION'] = '5.0'
      config.build_settings['ENABLE_BITCODE'] = 'NO'
      config.build_settings['ENABLE_USER_SCRIPT_SANDBOXING'] = 'NO'
      # Runs #7/#8 timed out at 60 min in Archive even with incremental -O:
      # 55 targets (Stripe/Firebase/GoogleMaps static pods) + 48k-line app
      # on a 3-core/7GB runner. -Onone + dwarf (no dSYM) is the fastest
      # archive; restore -O before a public App Store release if desired.
      config.build_settings['SWIFT_COMPILATION_MODE'] = 'incremental'
      config.build_settings['COMPILER_INDEX_STORE_ENABLE'] = 'NO'
      if config.name == 'Release'
        config.build_settings['SWIFT_OPTIMIZATION_LEVEL'] = '-Onone'
        config.build_settings['DEBUG_INFORMATION_FORMAT'] = 'dwarf'
          config.build_settings['GCC_OPTIMIZATION_LEVEL'] = '0'
      end
      if target.respond_to?(:product_type) && target.product_type == "com.apple.product-type.bundle"
        config.build_settings['CODE_SIGNING_ALLOWED'] = 'NO'
      end
    end
  end
  installer.aggregate_targets.each do |aggregate_target|
    aggregate_target.user_project.native_targets.each do |target|
      target.build_configurations.each do |config|
        config.build_settings['ENABLE_USER_SCRIPT_SANDBOXING'] = 'NO'
        # App target inherits -Owholemodule from project Release config;
        # override the same way as pods (see above).
        config.build_settings['SWIFT_COMPILATION_MODE'] = 'incremental'
        config.build_settings['COMPILER_INDEX_STORE_ENABLE'] = 'NO'
        if config.name == 'Release'
          config.build_settings['SWIFT_OPTIMIZATION_LEVEL'] = '-Onone'
          config.build_settings['DEBUG_INFORMATION_FORMAT'] = 'dwarf'
          config.build_settings['GCC_OPTIMIZATION_LEVEL'] = '0'
        end
      end
    end
    aggregate_target.user_project.save
  end
end
