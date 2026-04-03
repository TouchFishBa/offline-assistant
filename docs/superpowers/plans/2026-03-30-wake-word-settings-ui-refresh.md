# Wake Word Settings UI Refresh Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Refine the wake word settings screen so the switch/status block feels like one unified settings card, the custom wake word section uses a cleaner single-card layout, and the custom wake word block appears before the threshold block.

**Architecture:** Keep all wake-word behavior, persistence, and threshold logic unchanged. Only adjust the widget composition inside the existing screen so layout hierarchy, spacing, and inner panel usage match the approved mockup while still following theme colors and existing provider state.

**Tech Stack:** Flutter, Provider, existing theme extension helpers

---

### Task 1: Refresh the wake word settings screen layout

**Files:**
- Modify: `D:/temp/pojie/mobile_app/lib/screens/settings/wake_word_settings_screen.dart`

- [ ] **Step 1: Reorder the sections**

Move the custom wake word module before the threshold/stats module while preserving all current state and callbacks.

- [ ] **Step 2: Simplify the switch/status block**

Keep the switch card and permission card inside the same visual language, but replace the extra nested status card with a simple status text line inside the main switch block.

- [ ] **Step 3: Simplify the custom wake word block**

Keep one outer card only. Remove the extra framed “add new wake word” sub-card so the input and add button sit directly in the outer card. Keep the added-keyword list as the lower part of the same module.

- [ ] **Step 4: Keep theme-driven styling intact**

Reuse existing theme colors, borders, and radii so the refreshed layout still changes with the current theme.

- [ ] **Step 5: Verify build**

Run: `flutter build apk --debug`
Expected: build succeeds and outputs debug APK.
