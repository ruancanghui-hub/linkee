#!/usr/bin/env ruby
# 将 LianjiShareExtension 注册到 Runner.xcodeproj（仅需运行一次）
# 用法：cd source/src/ios && ruby tool/add_share_extension.rb

require 'xcodeproj'

IOS_DIR = File.expand_path('..', __dir__)
PROJECT_PATH = File.join(IOS_DIR, 'Runner.xcodeproj')
EXT_DIR = 'LianjiShareExtension'
EXT_NAME = 'LianjiShareExtension'
APP_GROUP = 'group.com.nightelf.365till'
MAIN_BUNDLE = 'com.nightelf.linkee'
EXT_BUNDLE = 'com.nightelf.linkee.share'

project = Xcodeproj::Project.open(PROJECT_PATH)
runner = project.targets.find { |t| t.name == 'Runner' }
abort('Runner target not found') unless runner

if project.targets.any? { |t| t.name == EXT_NAME }
  puts "#{EXT_NAME} target already exists — skipping"
  exit 0
end

ext_group = project.main_group.find_subpath(EXT_DIR, true)
ext_group.set_source_tree('<group>')
ext_group.set_path(EXT_DIR)

swift_ref = ext_group.new_file('ShareViewController.swift')
plist_ref = ext_group.new_file('Info.plist')
ent_ref = ext_group.new_file('LianjiShareExtension.entitlements')

ext_target = project.new_target(
  :app_extension,
  EXT_NAME,
  :ios,
  '14.0'
)

ext_target.product_reference.name = "#{EXT_NAME}.appex"
ext_target.product_reference.path = "#{EXT_NAME}.appex"

ext_target.add_file_references([swift_ref])
ext_target.build_configurations.each do |config|
  config.build_settings['INFOPLIST_FILE'] = "#{EXT_DIR}/Info.plist"
  config.build_settings['CODE_SIGN_ENTITLEMENTS'] = "#{EXT_DIR}/LianjiShareExtension.entitlements"
  config.build_settings['PRODUCT_BUNDLE_IDENTIFIER'] = EXT_BUNDLE
  config.build_settings['PRODUCT_NAME'] = '$(TARGET_NAME)'
  config.build_settings['SWIFT_VERSION'] = '5.0'
  config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '14.0'
  config.build_settings['TARGETED_DEVICE_FAMILY'] = '1,2'
  config.build_settings['SKIP_INSTALL'] = 'YES'
  config.build_settings['APPLICATION_EXTENSION_API_ONLY'] = 'YES'
  config.build_settings['LD_RUNPATH_SEARCH_PATHS'] = [
    '$(inherited)',
    '@executable_path/Frameworks',
    '@executable_path/../../Frameworks'
  ]
  config.build_settings['DEVELOPMENT_TEAM'] = runner.build_configurations.first.build_settings['DEVELOPMENT_TEAM']
  config.build_settings['CURRENT_PROJECT_VERSION'] = '$(FLUTTER_BUILD_NUMBER)'
  config.build_settings['MARKETING_VERSION'] = '$(FLUTTER_BUILD_NAME)'
  config.build_settings['GENERATE_INFOPLIST_FILE'] = 'NO'
end

embed_phase = runner.copy_files_build_phases.find { |p| p.name == 'Embed Foundation Extensions' }
unless embed_phase
  embed_phase = project.new(Xcodeproj::Project::Object::PBXCopyFilesBuildPhase)
  embed_phase.name = 'Embed Foundation Extensions'
  embed_phase.symbol_dst_subfolder_spec = :plug_ins
  # 须在 Thin Binary 之前，避免 Xcode 构建循环依赖
  thin_idx = runner.build_phases.index { |p| p.display_name == 'Thin Binary' }
  insert_at = thin_idx || runner.build_phases.length
  runner.build_phases.insert(insert_at, embed_phase)
end

build_file = embed_phase.add_file_reference(ext_target.product_reference)
build_file.settings = { 'ATTRIBUTES' => ['RemoveHeadersOnCopy'] }

runner.add_dependency(ext_target)

project.save
puts "Added #{EXT_NAME} target and embedded in Runner."
