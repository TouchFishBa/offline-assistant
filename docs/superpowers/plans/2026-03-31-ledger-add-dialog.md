# Ledger Add Dialog Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Make the ledger page floating `+` button open a create-transaction dialog that reuses the existing edit UI with empty inputs.

**Architecture:** Reuse the current ledger edit dialog as a dual-mode form. Add a create mode with empty defaults and a save path that inserts a new expense transaction, then refresh the ledger list.

**Tech Stack:** Flutter, Provider, existing `DatabaseService`, widget tests

---

### Task 1: Add failing tests for create mode dialog

**Files:**
- Create: `D:\temp\pojie\mobile_app\test\screens\ledger_dialog_test.dart`
- Modify: `D:\temp\pojie\mobile_app\lib\screens\ledger\ledger_screen.dart`

- [ ] **Step 1: Write the failing test**
- [ ] **Step 2: Run the test to verify it fails**
- [ ] **Step 3: Implement minimal dialog create mode**
- [ ] **Step 4: Re-run the test to verify it passes**

### Task 2: Wire ledger floating action button to the create dialog

**Files:**
- Modify: `D:\temp\pojie\mobile_app\lib\screens\ledger\ledger_screen.dart`

- [ ] **Step 1: Replace the snackbar-only FAB behavior with dialog opening**
- [ ] **Step 2: Add create success callback to refresh ledger data**
- [ ] **Step 3: Run targeted tests**

### Task 3: Verify build

**Files:**
- No source changes expected

- [ ] **Step 1: Run targeted widget tests**
- [ ] **Step 2: Run `flutter build apk --debug`**
