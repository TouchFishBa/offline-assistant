import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:voice_assistant/providers/app_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'ensureSenseVoiceReadyForManualInput exposes stt loading stage while initializing',
    () async {
      final appProvider = AppProvider();
      final completer = Completer<void>();

      appProvider.debugSetInitializeSenseVoiceOverride(() => completer.future);

      final loadingFuture = appProvider.ensureSenseVoiceReadyForManualInput();

      expect(appProvider.modelLoadingStage, ModelLoadingStage.stt);
      expect(appProvider.isBlockingModelLoading, isTrue);

      completer.complete();
      final result = await loadingFuture;

      expect(result, isTrue);
      expect(appProvider.isSenseVoiceInitialized, isTrue);
      expect(appProvider.modelLoadingStage, ModelLoadingStage.idle);
      expect(appProvider.isBlockingModelLoading, isFalse);
    },
  );
}
