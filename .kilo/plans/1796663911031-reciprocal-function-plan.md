# Implementation Plan: Reciprocal Function (1/x)

## Phase 1 – Analysis Summary

### Key Findings

1. **`_buttonNames` already contains 1/x** (line 1855):
   ```dart
   '1/x': ['Převrácená hodnota', 'Reciprocal'],
   ```

2. **Scientific keypad layout** (7×4 grid = 28 cells):
   - Numeric page: 25 buttons (indices 0-24) + 3 empty cells
   - Functions page: 27 buttons (indices 0-26) + 1 empty cell
   - `DMS` appears on BOTH pages (lines 13157, 13195)

3. **`_quickAccessCandidates`** (lines 977-1002) – 27 functions, 1/x NOT included

4. **_handleButtonPressed pattern** for unary functions on result (lines 11932-11958):
   - Functions like SIN, COS, √, etc. wrap `ANS` when `_hasResult`
   - They set `display = '$label(ANS)'` and `_cursorPosition = display.length`

5. **Rational arithmetic** via `tryEvaluateRational()` and `Rational` class
   - Exact reciprocal: `Rational(denominator, numerator)` – throws `RationalZeroDenominator` for 0
   - `_expandAnsForRational()` expands ANS to exact rational for chaining

6. **Result metadata** (`_lastExact`, `_lastExactKey`, `_resultGeneration`)
   - Validity checked via `_isLastExactValid` (key + generation match)
   - `_validRational` getter returns exact Rational if available

7. **Announcement mechanism**: `announceEvent()` with `SpeechCategory.actionConfirm`
   - Single channel: Semantics liveRegion when screen reader active, else TTS
   - `isNumeric: true` for numeric results

8. **Pending result recomputation**: `_recomputePendingResult()` evaluates display live

---

## Phase 2 – Implementation Plan

### A) Computational Mechanism

**Location**: New case in `_handleButtonPressed()` (around line 12557, after LN block)

**Algorithm**:
```dart
// 1. Determine input value:
//    a) If display has expression → evaluate it (pending or full)
//    b) Else if _hasResult and _lastNumericValue != null → use _lastNumericValue
//    c) Else → error "no value"

// 2. Compute reciprocal:
//    - Try exact rational path first (if display evaluates to rational)
//    - Fallback to numeric 1/value
//    - Division by zero → throw CalcError(divisionByZero)

// 3. Update state:
//    - _lastResult = formatted result
//    - _lastNumericValue = numeric result
//    - _lastExact = RationalValue if exact, else null
//    - _lastExactKey = _lastResult
//    - _resultGeneration++
//    - _hasResult = true
//    - display = '' (confirmed result)
//    - _cursorPosition = 0

// 4. Announce result via announceEvent()
```

**Repeated presses**: Since `_hasResult` becomes true and display cleared, subsequent 1/x presses will:
- Hit the `_hasResult` guard at line 11925
- Match the new `else if` branch for `1/x` (added alongside SIN/COS/etc.)
- Set `display = '1/x(ANS)'` and re-evaluate

### B) Button Placement

**Strategy**: Replace duplicate `DMS` on functions page with `1/x`

**Changes**:
1. `lib/calculator_screen.dart` line 13157: Change `'DMS'` → `'1/x'` in functions page btns
2. Keep `DMS` on numeric page (line 13195) – required for DMS input
3. Add `'1/x'` to `_quickAccessCandidates` (after line 1001)

**Grid position**: Functions page index 16 (was DMS) → row 4, col 0
- Current functions page layout (27 buttons):
  - Row 0: SIN, COS, TAN, ASIN
  - Row 1: ACOS, ATAN, √, ∛
  - Row 2: ⁿ√, !, LOG, LN
  - Row 3: x², x³, ^, π
  - Row 4: e, DMS, °→', '→°  ← DMS at index 16
  - Row 5: °→RAD, RAD→°, ABS, ±
  - Row 6: ANS, C, DEL, =

- New: Row 4, col 0 = `1/x` (index 16)

### C) Exact Rational Arithmetic

**Integration points**:
1. In `_handleButtonPressed` for `1/x`:
   - Use `_expandAnsForRational(display)` if display contains ANS
   - Call `tryEvaluateRational()` on the expression
   - If `RationalOk` → compute exact reciprocal: `Rational(den, num)`
   - If `RationalUnsupported` → fallback to numeric

2. In `calculateResult()` (for `=` confirmation):
   - Already handles exact rational path – no changes needed

3. Metadata handling:
   - On exact result: `_lastExact = RationalValue(reciprocal)`, `_lastExactKey = _lastResult`
   - On approximate: `_lastExact = null`, `_lastExactKey = ''`
   - Generation increment invalidates stale metadata automatically

**Edge cases**:
- `1/0` → `RationalZeroDenominator` → mapped to `CalcError(divisionByZero)` via `_mapRationalFailure`
- Surd values (e.g., √2) → no exact reciprocal → numeric fallback, no false exact metadata
- Large rationals → `RationalLimitExceeded` → mapped to `CalcError(invalidOperation)`

### D) History, ANS, Display

- **History**: `_addToHistory('1/x(expr)', result, ...)` – same as other functions
- **ANS**: `_lastNumericValue` updated; `_validRational` available for chaining
- **Display**: 
  - Immediate result shown on bottom display (display cleared, result in `_lastResult`)
  - `_pendingResultString` updated via `_recomputePendingResult()`
  - Fraction toggle works on result via existing `_validRationalNonTrivial`

### E) Accessibility

**Button label**: Already in `_buttonNames`:
```dart
'1/x': ['Převrácená hodnota', 'Reciprocal'],
```

**Announcement**:
- Use existing `announceEvent()` with `category: SpeechCategory.actionConfirm`, `isNumeric: true`
- Single announcement (no duplicate TTS) – follows R4/R7 architecture
- Result spoken via `_spokenForDisplay()` → `_numberToSpeech()` → localized decimal separator

**Focus/Navigation**:
- Button is standard `buildButton()` → focusable, readable by screen readers
- No new Semantics widgets needed
- Rapid presses: each press triggers one announcement (generation-based deduplication in liveRegion)

### F) Tests to Add

**File**: `test/reciprocal_test.dart` (new)

1. **Basic toggle**: `5 → 1/x → 0.2 → 1/x → 5 → 1/x → 0.2`
2. **Fraction toggle**: `2/3 → 1/x → 3/2 → 1/x → 2/3` (exact rational)
3. **Pending expression**: `2+3 → 1/x → 0.2` (no `=` needed)
4. **Confirmed result**: `5 = → 1/x → 0.2`
5. **Division by zero**: `0 → 1/x → Error (cannot divide by zero)`
6. **Empty input**: `1/x` with no value → error announcement
7. **Invalid expression**: `2+ → 1/x` → uses `_lastValidPendingString` or error
8. **Exact rational metadata**: Verify `_validRational` after 1/x on fraction
9. **Metadata invalidation**: After new calculation, old `_lastExact` not reused
10. **Keypad presence**: `1/x` at functions page index 16, stable 7×4 grid
11. **Accessibility**: Button has correct semantic label; announcement via single channel

**Test utilities**: Use `handleButtonPressedForTest()` and getters:
- `displayForTest`, `lastResultForTest`, `lastNumericValueForTest`
- `hasResultForTest`, `validRationalForTest`
- `scientificFunctionsPageForTest`

### G) Regression Risks

| Risk | Mitigation |
|------|------------|
| Keypad layout shift | Only replace DMS at index 16; numeric page unchanged; tests verify positions |
| Duplicate DMS removal | DMS remains on numeric page (required for DMS input cycling) |
| Metadata staleness | Generation increment on every result; `_isLastExactValid` guards |
| Double announcement | Use `announceEvent()` only; never `say()` + `announceEvent()` |
| Rational limit exceeded | Mapped to `CalcError(invalidOperation)` not silent fallback |
| Pending expression eval | Reuse `_recomputePendingResult()` logic; handle incomplete expressions |
| Quick access dialog | Add to `_quickAccessCandidates`; test verifies 5 items shown |

---

## Implementation Order

1. **Add `1/x` case in `_handleButtonPressed()`** (computational logic)
2. **Update functions page keypad** (replace DMS with 1/x at index 16)
3. **Add `1/x` to `_quickAccessCandidates`**
4. **Write tests** in `test/reciprocal_test.dart`
5. **Run tests**: `flutter test test/reciprocal_test.dart`
6. **Run full test suite**: `flutter test`
7. **Static analysis**: `flutter analyze`

---

## Manual Testing Checklist (Post-Implementation)

### Windows + NVDA
- [ ] Press `5`, then `1/x` → NVDA announces "0,2" (Czech) / "0.2" (English)
- [ ] Press `1/x` again → announces "5"
- [ ] Press `1/x` third time → announces "0,2"
- [ ] Type `2/3`, press `1/x` → announces "3/2" (exact fraction)
- [ ] Type `2+3`, press `1/x` (no `=`) → announces "0,2"
- [ ] Press `=` to confirm, then `1/x` → announces "0,2"
- [ ] Press `0`, then `1/x` → announces "Chyba: nelze dělit nulou"
- [ ] Press `1/x` on empty display → announces error
- [ ] Navigate to functions page via Tab → `1/x` button focused, label read as "Převrácená hodnota"
- [ ] Rapid press `1/x` 5x → each result announced once, no stutter

### Android + TalkBack
- [ ] Same scenarios as Windows
- [ ] TalkBack announces button as "Reciprocal" when focused
- [ ] Result announced via live region, no duplicate TTS
- [ ] Quick access dialog opens, `1/x` in list, selectable

---

## Files to Modify

1. `lib/calculator_screen.dart`:
   - `_handleButtonPressed()`: Add `1/x` case (computational logic)
   - `_buildMainKeyboard()`: Functions page btns (line ~13157)
   - `_quickAccessCandidates`: Add `'1/x'` (line ~1002)

2. `test/reciprocal_test.dart` (new file)

---

## Acceptance Criteria

- [ ] All 11 automated tests pass
- [ ] `flutter test` passes (no regressions)
- [ ] `flutter analyze` passes (no new issues)
- [ ] Keypad spatial stability tests pass (T1-T6)
- [ ] Manual NVDA/TalkBack verification complete