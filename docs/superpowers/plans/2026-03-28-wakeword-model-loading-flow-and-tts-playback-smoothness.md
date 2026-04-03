# Wakeword Model Loading Flow And TTS Playback Smoothness Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make model loading explicit and predictable: show a blocking progress dialog only when the user taps "开启随时唤醒", and on app relaunch (after process death) show a startup loading dialog that loads LLM + STT + TTS before normal usage; meanwhile reduce TTS playback stutter.

**Architecture:** Add a unified voice model loading orchestrator in `AppProvider` with stage-based progress (`LLM/STT/TTS`) and UI-facing loading state. Wake-word settings page triggers loading only on explicit enable tap; app bootstrap checks persisted wake-word enable flag and runs full startup loading if enabled. TTS playback stutter is reduced by introducing playback warm resources and removing synchronous heavy work from playback hot path.

**Tech Stack:** Flutter (`provider`, `ChangeNotifier`), existing `AppProvider`, `LlmService`, `SenseVoiceService`, `TTSService`, `WakeWordSettingsService`, Flutter dialogs, Android native channels already present.

---

### File Structure / Ownership

- Modify: `mobile_app/lib/providers/app_provider.dart`
  - Own global loading state, stage transitions, startup/full loading pipeline, and public methods for enable-flow trigger.
- Modify: `mobile_app/lib/services/app_startup_orchestrator.dart`
  - Support full startup loading path when wake-word persisted enabled.
- Modify: `mobile_app/lib/screens/settings/wake_word_settings_screen.dart`
  - Trigger explicit loading dialog only when user taps enable switch.
- Modify: `mobile_app/lib/main.dart`
  - Hook startup loading state display gate.
- Create: `mobile_app/lib/widgets/model_loading_dialog.dart`
  - Reusable modal for staged loading messages and user guidance copy.
- Modify: `mobile_app/lib/services/tts_service.dart`
  - Move expensive preparation out of playback path, add safe prewarm and playback buffering optimization.
- Modify: `mobile_app/test/services/app_startup_orchestrator_test.dart`
  - Cover startup behavior when wake-word enabled.
- Create: `mobile_app/test/providers/model_loading_flow_test.dart`
  - Cover staged state transitions and explicit trigger behavior.
- Create: `mobile_app/test/widgets/model_loading_dialog_test.dart`
  - Verify displayed stage text and guidance copy.

---

### Task 1: Add Unified Model Loading State Machine

**Files:**
- Modify: `mobile_app/lib/providers/app_provider.dart`
- Test: `mobile_app/test/providers/model_loading_flow_test.dart`

- [ ] **Step 1: Write failing provider tests for staged loading state**
  - Add tests for:
    - explicit enable flow enters loading state only after toggle tap;
    - startup flow enters loading state when persisted wake-word is enabled;
    - stage labels transition in order: `LLM -> STT -> TTS -> done`;
    - loading completion unlocks app usage flags.

- [ ] **Step 2: Run tests to verify failure**
  - Run: `flutter test test/providers/model_loading_flow_test.dart`
  - Expected: FAIL because new loading state API does not exist yet.

- [ ] **Step 3: Implement minimal provider state machine**
  - Add `ModelLoadingStage` enum and fields:
    - `isBlockingModelLoading`
    - `currentLoadingStage`
    - `loadingStageMessage`
    - `loadingHintMessage`
  - Add public methods:
    - `startEnableWakeWordFlowWithLoading()`
    - `runStartupModelLoadingIfNeeded()`
  - Ensure enable path starts only on explicit user toggle action.

- [ ] **Step 4: Run tests to verify pass**
  - Run: `flutter test test/providers/model_loading_flow_test.dart`
  - Expected: PASS.

- [ ] **Step 5: Commit**
  - `git add mobile_app/lib/providers/app_provider.dart mobile_app/test/providers/model_loading_flow_test.dart`
  - `git commit -m "feat: add staged model loading state machine in app provider"`

---

### Task 2: Enforce Explicit Enable-Button Trigger Rule

**Files:**
- Modify: `mobile_app/lib/screens/settings/wake_word_settings_screen.dart`
- Modify: `mobile_app/lib/providers/app_provider.dart`
- Test: `mobile_app/test/widgets/model_loading_dialog_test.dart`

- [ ] **Step 1: Write failing widget test**
  - Verify:
    - permission refresh alone does not open loading dialog;
    - toggling switch to ON calls explicit enable API and opens blocking dialog.

- [ ] **Step 2: Run test to verify failure**
  - Run: `flutter test test/widgets/model_loading_dialog_test.dart`
  - Expected: FAIL due to missing dialog/component wiring.

- [ ] **Step 3: Implement setting-page trigger logic**
  - In `_toggleWakeWord(true)` call provider explicit loading API.
  - Keep permission checks first, but do not show loading modal until toggle action occurs.
  - Prevent duplicate trigger with `isWakeWordToggling`.

- [ ] **Step 4: Run test to verify pass**
  - Run: `flutter test test/widgets/model_loading_dialog_test.dart`
  - Expected: PASS.

- [ ] **Step 5: Commit**
  - `git add mobile_app/lib/screens/settings/wake_word_settings_screen.dart mobile_app/lib/providers/app_provider.dart mobile_app/test/widgets/model_loading_dialog_test.dart`
  - `git commit -m "feat: trigger wakeword model loading only on explicit enable tap"`

---

### Task 3: Add Blocking Loading Modal and User Guidance Copy

**Files:**
- Create: `mobile_app/lib/widgets/model_loading_dialog.dart`
- Modify: `mobile_app/lib/main.dart`
- Modify: `mobile_app/lib/screens/settings/wake_word_settings_screen.dart`
- Test: `mobile_app/test/widgets/model_loading_dialog_test.dart`

- [ ] **Step 1: Write failing widget assertions**
  - Verify dialog includes:
    - current stage label (`正在加载 LLM/STT/TTS`);
    - blocking behavior;
    - guidance text:
      - "不想重复加载模型，请将 App 挂在后台，不要杀掉进程。"
      - "应用后台已做低功耗优化，日常使用省电。"

- [ ] **Step 2: Run tests to verify failure**
  - Run: `flutter test test/widgets/model_loading_dialog_test.dart`
  - Expected: FAIL because dialog does not exist.

- [ ] **Step 3: Implement dialog and app-level gate**
  - Build reusable `ModelLoadingDialog`.
  - In app root or wakeword settings flow, show blocking modal while `isBlockingModelLoading == true`.
  - Disallow command send while loading; allow text input only if current product behavior requires (no submit).

- [ ] **Step 4: Run tests to verify pass**
  - Run: `flutter test test/widgets/model_loading_dialog_test.dart`
  - Expected: PASS.

- [ ] **Step 5: Commit**
  - `git add mobile_app/lib/widgets/model_loading_dialog.dart mobile_app/lib/main.dart mobile_app/lib/screens/settings/wake_word_settings_screen.dart mobile_app/test/widgets/model_loading_dialog_test.dart`
  - `git commit -m "feat: add blocking staged model loading dialog with user guidance"`

---

### Task 4: Startup Relaunch Flow (After Process Kill)

**Files:**
- Modify: `mobile_app/lib/services/app_startup_orchestrator.dart`
- Modify: `mobile_app/lib/providers/app_provider.dart`
- Modify: `mobile_app/test/services/app_startup_orchestrator_test.dart`

- [ ] **Step 1: Write failing startup tests**
  - Add case: when persisted wake-word enabled, bootstrap runs full sequence `LLM -> STT -> TTS`.
  - Add case: when disabled, bootstrap only prepares LLM.

- [ ] **Step 2: Run test to verify failure**
  - Run: `flutter test test/services/app_startup_orchestrator_test.dart`
  - Expected: FAIL for new full-sequence expectation.

- [ ] **Step 3: Implement startup orchestration changes**
  - Extend orchestrator callback contract to support full staged loading method.
  - Wire provider bootstrap to run startup model loading and surface stage updates for modal.

- [ ] **Step 4: Run test to verify pass**
  - Run: `flutter test test/services/app_startup_orchestrator_test.dart`
  - Expected: PASS.

- [ ] **Step 5: Commit**
  - `git add mobile_app/lib/services/app_startup_orchestrator.dart mobile_app/lib/providers/app_provider.dart mobile_app/test/services/app_startup_orchestrator_test.dart`
  - `git commit -m "feat: load llm stt tts on startup when wakeword is enabled"`

---

### Task 5: TTS Playback Stutter Optimization (Hot Path)

**Files:**
- Modify: `mobile_app/lib/services/tts_service.dart`
- Modify: `mobile_app/lib/providers/app_provider.dart`
- Test: `mobile_app/test/providers/model_loading_flow_test.dart` (or dedicated TTS test if present)

- [ ] **Step 1: Write failing behavior test or instrumentation assertion**
  - Validate playback call does not perform first-time heavy model asset copy in hot path once preloaded.
  - Validate `speak()` fast path when initialized.

- [ ] **Step 2: Run test to verify failure**
  - Run: `flutter test test/providers/model_loading_flow_test.dart`
  - Expected: FAIL for playback-hot-path expectation.

- [ ] **Step 3: Implement playback optimizations**
  - Ensure all model/data file copies happen in loading phase, not `speak` call.
  - Keep `speak` path limited to synth + file write + playback.
  - Reduce per-speak overhead (avoid repeated expensive checks/logging on release path).
  - If needed, pre-create audio output resources and reuse them.

- [ ] **Step 4: Run tests to verify pass**
  - Run: `flutter test test/providers/model_loading_flow_test.dart`
  - Expected: PASS.

- [ ] **Step 5: Commit**
  - `git add mobile_app/lib/services/tts_service.dart mobile_app/lib/providers/app_provider.dart mobile_app/test/providers/model_loading_flow_test.dart`
  - `git commit -m "perf: move tts heavy work out of playback hot path"`

---

### Task 6: Integration Verification And Build

**Files:**
- Modify (if needed): `mobile_app/test/screens/home_screen_loading_state_test.dart`
- Verify build output only (no file edits required if passing)

- [ ] **Step 1: Add/adjust integration widget checks**
  - Ensure app blocks normal usage while startup staged loading dialog is visible.
  - Ensure enable-flow dialog appears only after switch ON tap.

- [ ] **Step 2: Run focused test set**
  - `flutter test test/services/voice_activation_policy_test.dart`
  - `flutter test test/services/app_startup_orchestrator_test.dart`
  - `flutter test test/providers/model_loading_flow_test.dart`
  - `flutter test test/widgets/model_loading_dialog_test.dart`
  - `flutter test test/screens/home_screen_loading_state_test.dart`

- [ ] **Step 3: Build debug apk**
  - Run: `flutter build apk --debug`
  - Expected: build success, no compile error.

- [ ] **Step 4: Manual acceptance checklist**
  - First-time enable flow:
    - grant permissions first;
    - tap enable switch;
    - blocking staged dialog appears and shows model-by-model status.
  - Relaunch after process kill:
    - startup dialog appears;
    - LLM/STT/TTS finish before app usable.
  - Dialog copy contains background-keep + low-power guidance.
  - TTS playback stutter noticeably reduced vs baseline.

- [ ] **Step 5: Final commit**
  - `git add mobile_app`
  - `git commit -m "feat: staged wakeword model loading flow with startup gate and smoother tts playback"`

