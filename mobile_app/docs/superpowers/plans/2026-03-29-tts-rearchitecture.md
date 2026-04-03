# TTS Rearchitecture Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the current unstable, over-complicated TTS pipeline with a simpler official-style Kokoro flow that no longer blocks the wake-word enable screen, no longer cascades through multi-layer fallback logic, and restores audible reply playback.

**Architecture:** Keep TTS as a single-responsibility service: initialize model assets once, synthesize with `generateWithConfig`, write a WAV file, and play it through the existing native `playAudio` path. Move “blocking enable flow” and “background warm-up” responsibilities out of `TTSService` and into `AppProvider`, with explicit timeout/failure states so UI never hangs indefinitely.

**Tech Stack:** Flutter, Provider, sherpa_onnx 1.12.29, native Android audio playback via `MethodChannel`, Flutter regression tests.

---

### Task 1: Lock The New TTS Contract With Regression Tests

**Files:**
- Modify: `D:\temp\pojie\mobile_app\test\regressions\no_mojibake_strings_test.dart`
- Modify: `D:\temp\pojie\mobile_app\test\regressions\tts_speaker_probe_test.dart`
- Create: `D:\temp\pojie\mobile_app\test\providers\wake_word_tts_loading_flow_test.dart`

- [ ] **Step 1: Write the failing regression tests**

Add tests that enforce all of the following:
- `tts_service.dart` uses a single official-style synthesis path built around `generateWithConfig`
- `tts_service.dart` does not contain worker-silent → fresh-isolate → main-isolate cascading fallback logic
- `AppProvider.initializeTtsService()` / wake-word enable flow exposes a timeout-safe state transition and cannot stay in loading forever
- speaker probe logic is either removed or reduced to a bounded, deterministic set with a hard timeout

- [ ] **Step 2: Run the focused regression tests and capture the failure**

Run:
```powershell
flutter test test/regressions/no_mojibake_strings_test.dart test/regressions/tts_speaker_probe_test.dart test/providers/wake_word_tts_loading_flow_test.dart
```

Expected:
- At least one test fails because current implementation still contains overly complex fallback/probe behavior or blocking loading semantics.

- [ ] **Step 3: Keep the assertions narrow**

Make sure the tests only lock behavior that matters for this bug:
- bounded initialization
- official synthesis path
- no infinite loading
- no multi-layer retry architecture

- [ ] **Step 4: Commit the failing tests**

```powershell
git add test/regressions/no_mojibake_strings_test.dart test/regressions/tts_speaker_probe_test.dart test/providers/wake_word_tts_loading_flow_test.dart
git commit -m "test: lock simplified tts rearchitecture behavior"
```

### Task 2: Rewrite TTSService To Match The Official Minimal Flow

**Files:**
- Modify: `D:\temp\pojie\mobile_app\lib\services\tts_service.dart`
- Reference: `D:\temp\pojie\mobile_app\lib\services\tts_service.dart.bak`

- [ ] **Step 1: Read the current and backup TTS implementations completely**

Compare:
- current `tts_service.dart`
- backup `tts_service.dart.bak`

Identify exactly which parts are still needed:
- asset copy helpers
- WAV writing
- native `playAudio`
- callbacks for pause/resume recording

Identify exactly which parts should be removed:
- nested worker/fresh-isolate/main-isolate retry cascade
- long-running speaker probing during normal init
- any logic whose only purpose is silent-result recovery

- [ ] **Step 2: Write the minimal failing expectation if needed**

If the regression tests from Task 1 are still too broad, add a tiny targeted assertion that the service only has:
- initialize
- synthesize
- write WAV
- play WAV
- cleanup

- [ ] **Step 3: Rebuild `TTSService` around a single official-style generation path**

Implement:
- single background isolate or single controlled synthesis path
- `generateWithConfig`
- WAV file output
- `MethodChannel('com.example.voice_assistant/audio').invokeMethod('playAudio', {'filePath': ...})`

Keep:
- `_onBeforeSpeak`
- `_onAfterSpeak`
- cleanup of generated files

Remove:
- speaker-probe retry loops
- fresh isolate retry fallback
- main isolate synthesis fallback
- multi-branch “silent result recovery” logic

- [ ] **Step 4: Add a bounded initialization/warm-up API**

Expose a clean pair of responsibilities:
- `initialize()` means model/config/assets are ready
- optional `warmUp()` means one short best-effort background preparation, with timeout and no UI lock-in

`warmUp()` must:
- have a hard timeout
- never leave service in a permanently “preparing” state
- never recurse into alternative synthesis stacks

- [ ] **Step 5: Keep failure reporting explicit**

If TTS init or warm-up fails:
- return/throw a controlled error
- do not loop through many speaker ids indefinitely
- do not silently swallow a permanent failure state

- [ ] **Step 6: Run targeted analysis**

Run:
```powershell
flutter analyze lib/services/tts_service.dart
```

Expected:
- No analyzer errors in `tts_service.dart`

- [ ] **Step 7: Run the regression tests again**

Run:
```powershell
flutter test test/regressions/no_mojibake_strings_test.dart test/regressions/tts_speaker_probe_test.dart test/providers/wake_word_tts_loading_flow_test.dart
```

Expected:
- TTS architecture tests pass

- [ ] **Step 8: Commit the TTS rearchitecture**

```powershell
git add lib/services/tts_service.dart test/regressions/no_mojibake_strings_test.dart test/regressions/tts_speaker_probe_test.dart test/providers/wake_word_tts_loading_flow_test.dart
git commit -m "refactor: simplify kokoro tts pipeline"
```

### Task 3: Move Blocking / Timeout Responsibility Into AppProvider

**Files:**
- Modify: `D:\temp\pojie\mobile_app\lib\providers\app_provider.dart`
- Test: `D:\temp\pojie\mobile_app\test\providers\wake_word_tts_loading_flow_test.dart`

- [ ] **Step 1: Write the failing provider-level tests**

Cover these states:
- enabling wake word enters blocking model loading
- TTS stage cannot stay active indefinitely
- timeout or failure clears the loading stage
- provider surfaces a recoverable failure state/message instead of spinning forever

- [ ] **Step 2: Separate TTS “initialize” from “warm-up” in provider flow**

Refactor:
- `initializeTtsService()`
- `_runBlockingVoiceModelLoading()`
- `enableWakeWordFeature()`

So that:
- blocking UI waits only for essential initialization
- optional warm-up happens after success, as a bounded follow-up
- provider always clears `_modelLoadingStage` in success, timeout, and failure cases

- [ ] **Step 3: Add explicit timeout handling**

Use a single timeout constant for blocking TTS preparation. On timeout:
- mark wake-word enable as failed or degraded
- dismiss the blocking loading state
- keep the UI recoverable

- [ ] **Step 4: Keep wake-word state consistent**

If TTS init fails:
- do not leave `wakeWordEnabled=true` with an unusable TTS state unless that is explicitly intended
- keep runtime state and persisted state aligned

- [ ] **Step 5: Run targeted provider tests**

Run:
```powershell
flutter test test/providers/wake_word_tts_loading_flow_test.dart
```

Expected:
- Provider state transitions complete without hanging

- [ ] **Step 6: Run analysis for provider changes**

Run:
```powershell
flutter analyze lib/providers/app_provider.dart
```

Expected:
- No new analyzer errors in the modified provider flow

- [ ] **Step 7: Commit provider orchestration changes**

```powershell
git add lib/providers/app_provider.dart test/providers/wake_word_tts_loading_flow_test.dart
git commit -m "fix: bound wake word tts loading state"
```

### Task 4: Fix The Wake Word Settings Loading UX

**Files:**
- Modify: `D:\temp\pojie\mobile_app\lib\screens\settings\wake_word_settings_screen.dart`

- [ ] **Step 1: Review the current loading dialog conditions**

Trace:
- where the dialog is shown
- what provider state keeps it open
- how success/failure/timeout currently closes it

- [ ] **Step 2: Implement explicit success / timeout / failure UI states**

Requirements:
- loading dialog must close on success
- loading dialog must close on timeout
- loading dialog must close on failure
- failure must show a human-readable retry hint

- [ ] **Step 3: Preserve theme responsiveness**

Ensure the loading UI:
- still follows current theme tokens
- does not introduce hardcoded colors that ignore theme changes

- [ ] **Step 4: Add a manual retry path**

If TTS init fails:
- user can tap enable again without needing to restart the app
- the page state resets cleanly before retry

- [ ] **Step 5: Run a quick focused analyze pass**

Run:
```powershell
flutter analyze lib/screens/settings/wake_word_settings_screen.dart
```

Expected:
- No new analyzer errors in the settings screen

- [ ] **Step 6: Commit the UI flow fix**

```powershell
git add lib/screens/settings/wake_word_settings_screen.dart
git commit -m "fix: unblock wake word tts loading dialog"
```

### Task 5: End-To-End Verification On Device

**Files:**
- Verify: `D:\temp\pojie\mobile_app\build\app\outputs\flutter-apk\app-debug.apk`

- [ ] **Step 1: Run the full regression suite touched by this work**

Run:
```powershell
flutter test test/regressions/no_mojibake_strings_test.dart test/regressions/tts_speaker_probe_test.dart test/providers/wake_word_tts_loading_flow_test.dart
```

Expected:
- All relevant tests pass

- [ ] **Step 2: Build the debug APK**

Run:
```powershell
flutter build apk --debug
```

Expected:
- `build/app/outputs/flutter-apk/app-debug.apk` is produced successfully

- [ ] **Step 3: Install the APK on device**

Run:
```powershell
adb install -r build/app/outputs/flutter-apk/app-debug.apk
```

Expected:
- Install succeeds

- [ ] **Step 4: Validate the wake-word enable flow**

Manual verification:
- open “随时唤醒语音助手”
- tap enable
- confirm loading dialog does not remain forever
- confirm page settles into success or explicit failure state

- [ ] **Step 5: Validate audible playback**

Manual verification:
- wake once and listen for “我在”
- speak one normal command
- confirm the result reply has audible playback
- confirm app does not crash during enable or first reply

- [ ] **Step 6: Collect final logs only if behavior still fails**

If broken:
- capture filtered logcat for `TTSService`, `AppProvider`, `WakeWordService`
- compare against new bounded initialization design before making more fixes

- [ ] **Step 7: Commit final verification-safe changes**

```powershell
git add lib/services/tts_service.dart lib/providers/app_provider.dart lib/screens/settings/wake_word_settings_screen.dart test/regressions/no_mojibake_strings_test.dart test/regressions/tts_speaker_probe_test.dart test/providers/wake_word_tts_loading_flow_test.dart
git commit -m "fix: rearchitect wake word tts startup flow"
```
