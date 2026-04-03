# Startup Loading Phasing Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make app startup prioritize LLM readiness, keep text input usable sooner, and only restore TTS / wake word / STT in the background when the user has enabled wake word.

**Architecture:** Split the current monolithic `loadBuiltinModel()` startup chain into phased initialization. `main.dart` only kicks off app bootstrapping; `AppProvider` becomes the orchestrator that first loads the LLM, then conditionally initializes voice features according to persisted wake-word settings. Voice services keep their own readiness flags so UI can reflect partial readiness without blocking text usage.

**Tech Stack:** Flutter, Provider, SharedPreferences, MethodChannel-based LLM loading, sherpa-onnx TTS/STT/wake word services, Flutter widget tests.

---

### Task 1: Add failing tests for phased startup behavior

**Files:**
- Modify: `D:\temp\pojie\mobile_app\test\widget_test.dart`
- Create: `D:\temp\pojie\mobile_app\test\providers\app_provider_startup_test.dart`
- Modify: `D:\temp\pojie\mobile_app\lib\providers\app_provider.dart`

- [ ] **Step 1: Write the failing tests**

Add tests that verify:
- app startup can render without waiting for full voice stack readiness
- `AppProvider` can expose a phased startup state
- when wake word is disabled, startup does not eagerly initialize wake word / TTS / STT
- when wake word is enabled, startup schedules background initialization for the voice stack

- [ ] **Step 2: Run tests to verify they fail**

Run: `flutter test test\providers\app_provider_startup_test.dart test\widget_test.dart`
Expected: FAIL because phased startup API and behavior do not exist yet.

- [ ] **Step 3: Write minimal production hooks**

Add only the minimal provider and app-shell APIs needed for those tests to compile:
- a startup entrypoint distinct from `loadBuiltinModel()`
- readiness fields for `llm`, `tts`, `wakeWord`, `senseVoice`
- injectable/testable startup phases where needed

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test\providers\app_provider_startup_test.dart test\widget_test.dart`
Expected: PASS

### Task 2: Split startup into LLM-first and conditional background voice initialization

**Files:**
- Modify: `D:\temp\pojie\mobile_app\lib\main.dart`
- Modify: `D:\temp\pojie\mobile_app\lib\providers\app_provider.dart`
- Modify: `D:\temp\pojie\mobile_app\lib\services\llm_service.dart`
- Modify: `D:\temp\pojie\mobile_app\lib\services\tts_service.dart`
- Modify: `D:\temp\pojie\mobile_app\lib\services\wake_word_service.dart`
- Modify: `D:\temp\pojie\mobile_app\lib\screens\home\home_screen.dart`

- [ ] **Step 1: Write/extend failing tests for the new sequencing**

Add assertions covering:
- startup marks text path ready immediately after LLM succeeds
- TTS is initialized only in background phase
- wake word + STT restoration only happens when persisted wake-word setting is enabled
- home screen gating uses `llmReady`, not “all voice services ready”

- [ ] **Step 2: Run tests to verify they fail for the right reason**

Run: `flutter test test\providers\app_provider_startup_test.dart test\screens\home_screen_loading_state_test.dart`
Expected: FAIL because startup still uses the old monolithic sequence.

- [ ] **Step 3: Implement minimal phased startup**

Implement this sequence:
1. `main.dart` calls a new startup method instead of `loadBuiltinModel()`
2. provider loads LLM first and flips text-capable state as soon as it finishes
3. provider then conditionally starts background initialization for:
   - TTS
   - wake word service
   - STT / SenseVoice (only if wake word feature should be available at startup)
4. if wake word is disabled, skip background voice initialization entirely
5. preserve existing “open wake word later” behavior from the settings page

- [ ] **Step 4: Run tests to verify they pass**

Run: `flutter test test\providers\app_provider_startup_test.dart test\screens\home_screen_loading_state_test.dart`
Expected: PASS

### Task 3: Surface partial readiness in UI without blocking text workflow

**Files:**
- Modify: `D:\temp\pojie\mobile_app\lib\screens\home\home_screen.dart`
- Modify: `D:\temp\pojie\mobile_app\lib\screens\settings\wake_word_settings_screen.dart`
- Modify: `D:\temp\pojie\mobile_app\test\screens\home_screen_loading_state_test.dart`

- [ ] **Step 1: Write the failing UI test**

Add tests for:
- text input can become submittable once LLM is ready even if voice stack is still preparing
- wake word settings page can show “enabled but preparing” versus “enabled and ready”

- [ ] **Step 2: Run test to verify it fails**

Run: `flutter test test\screens\home_screen_loading_state_test.dart`
Expected: FAIL because UI only understands the old coarse model-loaded state.

- [ ] **Step 3: Implement minimal UI updates**

Update UI copy/state handling so:
- home screen loading status is tied to LLM readiness
- voice-specific statuses are shown only where relevant
- wake word settings page distinguishes enabled/configured from fully ready

- [ ] **Step 4: Run test to verify it passes**

Run: `flutter test test\screens\home_screen_loading_state_test.dart`
Expected: PASS

### Task 4: Verify startup flow end-to-end

**Files:**
- Test only

- [ ] **Step 1: Run focused Flutter tests**

Run: `flutter test test\providers\app_provider_startup_test.dart test\screens\home_screen_loading_state_test.dart test\widget_test.dart`
Expected: PASS

- [ ] **Step 2: Run static analysis on touched files**

Run: `flutter analyze lib\main.dart lib\providers\app_provider.dart lib\screens\home\home_screen.dart lib\screens\settings\wake_word_settings_screen.dart lib\services\llm_service.dart lib\services\tts_service.dart lib\services\wake_word_service.dart`
Expected: no new errors; existing unrelated infos may remain.

- [ ] **Step 3: Build Android debug APK**

Run: `./gradlew.bat assembleDebug --offline`
Working directory: `D:\temp\pojie\mobile_app\android`
Expected: BUILD SUCCESSFUL

