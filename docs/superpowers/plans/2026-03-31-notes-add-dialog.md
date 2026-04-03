# Notes Add Dialog Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the notes page floating `+` button open a create-record dialog that reuses the existing edit UI and supports choosing one of the three parent types.

**Architecture:** Reuse `EditRecordDialog` as a dual-mode dialog. Add a create mode with empty content, explicit parent-type selection (`MEDIA / TODO / NOTE`), and a save path that inserts a new record and refreshes the notes list.

**Tech Stack:** Flutter, Provider, existing `DatabaseService`, widget tests

---

### Task 1: Add failing dialog tests

**Files:**
- Create: `D:\temp\pojie\mobile_app\test\screens\notes_dialog_test.dart`
- Modify: `D:\temp\pojie\mobile_app\lib\screens\notes\notes_screen.dart`

- [ ] **Step 1: Write the failing test**
- [ ] **Step 2: Run the test to verify it fails**
- [ ] **Step 3: Implement minimal create mode**
- [ ] **Step 4: Re-run the test to verify it passes**

### Task 2: Wire notes page add button to the create dialog

**Files:**
- Modify: `D:\temp\pojie\mobile_app\lib\screens\notes\notes_screen.dart`

- [ ] **Step 1: Add the notes page floating action button**
- [ ] **Step 2: Open the create dialog from the button**
- [ ] **Step 3: Refresh records and notify provider on create success**

### Task 3: Verify

**Files:**
- No source changes expected

- [ ] **Step 1: Run targeted widget tests**
- [ ] **Step 2: Run `flutter build apk --debug`**
