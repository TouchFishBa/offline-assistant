import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('floating overlay service uses non-microphone foreground service type',
      () async {
    final manifest = await File('android/app/src/main/AndroidManifest.xml')
        .readAsString();

    expect(manifest, contains('android:name=".FloatingOverlayService"'));
    expect(manifest, contains('android:foregroundServiceType="dataSync"'));
    expect(
      manifest,
      isNot(contains('android:foregroundServiceType="microphone"')),
    );
  });
}
