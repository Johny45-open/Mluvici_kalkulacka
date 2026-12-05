# Accessibility Fixes Plan

## Summary
Fix three related accessibility issues in the Flutter calculator app affecting NVDA on Windows and TalkBack on Android.

---

## Issue 1: Duplicate/Incorrect Semantics in `_CollapsibleSection` (widgets.dart:3-34)

### Current Implementation
```dart
Semantics(
  button: true,
  expanded: _isExpanded,
  label: '${_isExpanded ? 'Sbalit' : 'Rozbalit'} ${widget.title}',
  child: ListTile(
    title: Text(widget.title),
    trailing: Icon(_isExpanded ? Icons.expand_less : Icons.expand_more),
    onTap: () => setState(() => _isExpanded = !_isExpanded),
  ),
),
```

### Problems
1. **Two semantic nodes**: Outer `Semantics(button: true)` + `ListTile` with `onTap` both create interactive semantic nodes
2. **Dynamic label**: Changes between "Rozbalit X" / "Sbalit X" instead of stable name
3. **NVDA doesn't announce state correctly**: The `expanded` property on the outer Semantics may not map to UIA ExpandCollapse pattern properly

### Solution: Replace with `ExpansionTile`
`ExpansionTile` has built-in accessibility support:
- Properly implements expand/collapse semantics
- Announces state changes via platform accessibility APIs
- Single semantic node for the header
- Stable title (doesn't change between expanded/collapsed)

### Implementation Details
```dart
class _CollapsibleSection extends StatefulWidget {
  final String title;
  final List<Widget> children;
  const _CollapsibleSection({required this.title, required this.children});
  @override
  State<_CollapsibleSection> createState() => _CollapsibleSectionState();
}

class _CollapsibleSectionState extends State<_CollapsibleSection> {
  bool _isExpanded = false;
  
  @override
  Widget build(BuildContext context) {
    return ExpansionTile(
      initiallyExpanded: _isExpanded,
      onExpansionChanged: (expanded) => setState(() => _isExpanded = expanded),
      title: Text(widget.title, style: const TextStyle(fontWeight: FontWeight.bold)),
      trailing: Icon(_isExpanded ? Icons.expand_less : Icons.expand_more),
      children: widget.children,
      // Ensure proper semantics
      tilePadding: EdgeInsets.zero,
      childrenPadding: EdgeInsets.zero,
    );
  }
}
```

**Key considerations:**
- `ExpansionTile` manages its own `expanded` state internally, but we need to sync with our `_isExpanded` for the trailing icon
- Use `onExpansionChanged` callback to update local state
- The title remains stable - screen reader announces "X, collapsed" or "X, expanded" automatically
- Preserve visual appearance: bold title, expand/collapse icon

---

## Issue 2: Duplicate Button Role in Tutorial Dialog (calculator_screen.dart:19600-19643)

### Current Implementation (lines 19598-19643)
```dart
Row(
  children: [
    TextButton(
      onPressed: _tabController.index > 0 ? () => ... : null,
      child: Semantics(
        button: true,
        enabled: _tabController.index > 0,
        label: widget.parent._s('Předchozí karta', 'Previous tab'),
        child: ExcludeSemantics(child: Text(widget.parent._s('Předchozí', 'Previous'))),
      ),
    ),
    // ...
    TextButton(
      onPressed: _tabController.index < widget.tabs.length - 1 ? () => ... : null,
      child: Semantics(
        button: true,
        enabled: _tabController.index < widget.tabs.length - 1,
        label: widget.parent._s('Další karta', 'Next tab'),
        child: ExcludeSemantics(child: Text(widget.parent._s('Další', 'Next'))),
      ),
    ),
  ],
)
```

### Problems
1. `TextButton` already creates a semantic button node
2. Inner `Semantics(button: true)` creates a SECOND button node
3. NVDA announces: "Tlačítko. Další karta tlačítko."

### Solution: Remove inner `Semantics(button: true)`, use `TextButton` properties

```dart
Row(
  children: [
    TextButton(
      onPressed: _tabController.index > 0 ? () => _tabController.animateTo(_tabController.index - 1) : null,
      // TextButton already has button semantics; use semanticLabel for accessible name
      semanticsLabel: widget.parent._s('Předchozí karta', 'Previous tab'),
      child: Text(widget.parent._s('Předchozí', 'Previous')),
    ),
    const Spacer(),
    ExcludeSemantics(child: Text('${_tabController.index + 1}/${widget.tabs.length}', style: const TextStyle(fontSize: 12))),
    const Spacer(),
    TextButton(
      onPressed: _tabController.index < widget.tabs.length - 1 ? () => _tabController.animateTo(_tabController.index + 1) : null,
      semanticsLabel: widget.parent._s('Další karta', 'Next tab'),
      child: Text(widget.parent._s('Další', 'Next')),
    ),
  ],
)
```

**Key points:**
- `TextButton.semanticsLabel` sets the accessible name without creating duplicate button role
- Disabled state is automatically handled by `onPressed: null`
- Visible text remains "Předchozí"/"Další", accessible name is "Předchozí karta"/"Další karta"
- Preserve keyboard navigation and focus order

---

## Issue 3: Regression Tests

### Files to Update

#### 1. `test/tutorial_dialog_a11y_test.dart`
Add tests for:
- Previous/Next buttons have exactly one button role each
- Correct accessible names ("Předchozí karta", "Další karta")
- Disabled state on first/last tab
- Keyboard activation works

#### 2. `test/dialog_accessibility_regression_test.dart` or new test file
Add tests for `_CollapsibleSection`:
- Exactly one semantic control per section
- Stable accessible name (section title only)
- Initial state is collapsed
- Activation toggles expanded state
- State change is properly announced
- No duplicate announcements

#### 3. `test/quick_memory_dialog_test.dart`
Verify collapsible sections in Advanced Functions dialog work correctly

### Test Approach
Use `tester.ensureSemantics()` and inspect `SemanticsNode` properties:
- `flagsCollection.isButton` - exactly one per control
- `label` - stable name
- `flagsCollection.isExpanded` / `hasFlag(SemanticsFlag.hasExpandedState)` - state tracking
- `actions` - tap action available

---

## Files to Modify

| File | Changes |
|------|---------|
| `lib/widgets.dart` | Replace `_CollapsibleSection` with `ExpansionTile`-based implementation |
| `lib/calculator_screen.dart` | Fix `_TutorialDialogState.build()` - Previous/Next buttons |
| `test/tutorial_dialog_a11y_test.dart` | Add regression tests for tutorial dialog buttons |
| `test/dialog_accessibility_regression_test.dart` | Add regression tests for collapsible sections |

---

## Validation Steps

1. Run `flutter analyze` - ensure no static analysis issues
2. Run existing tests: `flutter test test/tutorial_dialog_a11y_test.dart`
3. Run new regression tests
4. Run all accessibility-related tests: `flutter test test/*a11y* test/*accessibility*`
5. Manual verification with NVDA on Windows (if available)

---

## Risk Mitigation

- **ExpansionTile behavior differences**: Test that visual appearance matches (bold title, icon, padding)
- **State synchronization**: Ensure `_isExpanded` stays in sync with ExpansionTile internal state
- **Existing tests**: All existing tests should pass without modification (or with minimal updates)
- **Platform differences**: Verify behavior on both Windows (NVDA) and Android (TalkBack)