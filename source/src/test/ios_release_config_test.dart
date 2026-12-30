import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('iOS releases keep both extensions on the Flutter build number', () {
    final project = File(
      'ios/Runner.xcodeproj/project.pbxproj',
    ).readAsStringSync();
    final configs = project
        .split('isa = XCBuildConfiguration;')
        .skip(1)
        .map((entry) => entry.split('\n\t\t};').first);
    for (final target in ['Runner', 'LianjiShareExtension', 'WeekendWidget']) {
      final entries = configs.where(
        (entry) => entry.contains('INFOPLIST_FILE = $target/Info.plist;'),
      );
      expect(entries, hasLength(3), reason: target);
      for (final config in entries) {
        expect(
          config,
          contains(r'CURRENT_PROJECT_VERSION = "$(FLUTTER_BUILD_NUMBER)";'),
          reason: target,
        );
        if (target != 'Runner') {
          expect(
            config,
            contains(r'MARKETING_VERSION = "$(FLUTTER_BUILD_NAME)";'),
            reason: target,
          );
          expect(config, contains('Generated.xcconfig'), reason: target);
        }
      }
    }
  });

  test('App Store export keeps the selected version and exports to disk', () {
    final options = File(
      'ios/ExportOptions-AppStore.plist',
    ).readAsStringSync().replaceAll(RegExp(r'\s+'), '');
    expect(
      options,
      contains('<key>method</key><string>app-store-connect</string>'),
    );
    expect(options, contains('<key>destination</key><string>export</string>'));
    expect(
      options,
      contains('<key>manageAppVersionAndBuildNumber</key><false/>'),
    );
  });
}
