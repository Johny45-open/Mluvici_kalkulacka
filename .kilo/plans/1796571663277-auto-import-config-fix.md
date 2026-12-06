# Auto-Import Configuration Fix Plan

## Root Cause Analysis

### 1. File Name Mismatch (Primary Issue)
**Location**: `lib/auto_import.dart:9` and `lib/config_contract.dart:383-385`

- **Auto-import** only searches for: `mluvici_kalkulacka_config_v3.json`
- **Export** creates versioned files: `mluvici_kalkulacka_config_v${schemaVersion}.json` (v1, v2, or v3)
- **Result**: Configurations exported with schemaVersion 1 or 2 are never found by auto-import

### 2. Android SAF `readTreeFile` Error Handling Issues
**Location**: `android/app/src/main/kotlin/com/example/mluvici_kalkulacka/MainActivity.kt:92-119`

```kotlin
contentResolver.query(
    childrenUri,
    arrayOf(COLUMN_DOCUMENT_ID, COLUMN_DISPLAY_NAME),
    null, null, null
)?.use { cursor ->
    // ...
}
if (fileUri == null) throw IllegalStateException("File not found")
```

**Problems**:
- `query()` returns `null` for: empty directory, permission denied, system errors, actual missing file
- All cases throw "File not found" - no distinction between error types
- `getColumnIndex()` can return `-1` (column unavailable) → silent comparison failure
- `cursor.getString(idIndex)` can return `null` → invalid URI construction

### 3. Missing Multi-Version Search Strategy
Auto-import should search for supported versions in order: v3 → v2 → v1 (newest first)

---

## Affected Files & Methods

| File | Method/Line | Change Type |
|------|-------------|-------------|
| `lib/auto_import.dart` | `readAutoImportFile()` (line 73) | Core logic rewrite |
| `lib/auto_import.dart` | `autoImportFileName` constant (line 9) | Replace with versioned list |
| `lib/auto_import.dart` | Add `findConfigFile()` helper | New method |
| `android/.../MainActivity.kt` | `readTreeFile` handler (line 92-119) | Improve error handling |
| `test/auto_import_test.dart` | Add comprehensive tests | New test cases |

---

## Proposed Fix

### 1. Dart Side: Multi-Version File Search

**Replace** the single `autoImportFileName` constant with an ordered list of supported config filenames:

```dart
const _supportedConfigFiles = [
  'mluvici_kalkulacka_config_v3.json',
  'mluvici_kalkulacka_config_v2.json',
  'mluvici_kalkulacka_config_v1.json',
];
```

**New helper** `findConfigFile(String directory)` that:
1. Iterates through `_supportedConfigFiles` in order
2. For each filename, attempts to read (local or SAF)
3. Returns first successfully read `AutoImportFile` or appropriate error
4. Preserves existing validation pipeline

**Modify** `readAutoImportFile()` to use `findConfigFile()` instead of hardcoded filename.

### 2. Android Side: Improved SAF Error Handling

**Changes to `readTreeFile` handler**:

```kotlin
val cursor = contentResolver.query(
    childrenUri,
    arrayOf(COLUMN_DOCUMENT_ID, COLUMN_DISPLAY_NAME),
    null, null, null
)

if (cursor == null) {
    result.error("AUTO_IMPORT_ERROR", "QUERY_FAILED: Unable to list directory contents", null)
    return
}

val idIndex = cursor.getColumnIndex(COLUMN_DOCUMENT_ID)
val nameIndex = cursor.getColumnIndex(COLUMN_DISPLAY_NAME)

if (idIndex < 0 || nameIndex < 0) {
    cursor.close()
    result.error("AUTO_IMPORT_ERROR", "MISSING_COLUMNS: Required document columns unavailable", null)
    return
}

var fileUri: Uri? = null
cursor.use {
    while (it.moveToNext()) {
        val name = it.getString(nameIndex)
        val id = it.getString(idIndex)
        if (name == fileName && id != null) {
            fileUri = DocumentsContract.buildDocumentUriUsingTree(treeUri, id)
            break
        }
    }
}

if (fileUri == null) {
    result.error("AUTO_IMPORT_ERROR", "FILE_NOT_FOUND: '$fileName' not in directory", null)
    return
}

val bytes = contentResolver.openInputStream(fileUri)?.use { it.readBytes() }
if (bytes == null) {
    result.error("AUTO_IMPORT_ERROR", "READ_FAILED: Cannot read file content", null)
    return
}
result.success(bytes.toList())
```

**Key improvements**:
- Distinguish `QUERY_FAILED` vs `FILE_NOT_FOUND` vs `MISSING_COLUMNS` vs `READ_FAILED`
- Validate column indices before use
- Check `id` not null before building URI
- Proper cursor closing

### 3. Dart Side: Error Mapping

Update `readAutoImportFile()` to map new Android error codes:

```dart
if (code == 'AUTO_IMPORT_ERROR') {
  if (message.startsWith('FILE_NOT_FOUND:')) {
    return AutoImportOutcome.fileNotFound(message);
  }
  if (message.startsWith('QUERY_FAILED:')) {
    return AutoImportOutcome.failure('Unable to read directory: $message');
  }
  if (message.startsWith('MISSING_COLUMNS:')) {
    return AutoImportOutcome.failure('Directory listing incomplete: $message');
  }
  if (message.startsWith('READ_FAILED:')) {
    return AutoImportOutcome.permissionDenied(message);
  }
  // ...
}
```

---

## New Test Cases

### Dart Unit Tests (`test/auto_import_test.dart`)

| Test | Description |
|------|-------------|
| `finds v3 config when v1, v2, v3 all exist` | Prefers newest version |
| `finds v2 config when only v1, v2 exist` | Falls back to v2 |
| `finds v1 config when only v1 exists` | Falls back to v1 |
| `returns fileNotFound for empty directory (local)` | No config files present |
| `returns fileNotFound for empty directory (SAF)` | SAF query returns empty cursor |
| `returns failure for SAF query failure` | `contentResolver.query()` returns null |
| `returns failure for missing cursor columns` | Column indices < 0 |
| `returns permissionDenied for read failure` | `openInputStream` returns null |
| `returns invalidJson for malformed JSON` | JSON parse error |
| `returns invalidConfiguration for failed validation` | Valid JSON but invalid schema |
| `preserves original settings on import failure` | Settings unchanged after failed import |
| `successful auto-import on app restart` | Hash tracking works correctly |

### Android Instrumentation Tests (Separate)

| Test | Description |
|------|-------------|
| `readTreeFile finds file in tree` | Happy path |
| `readTreeFile returns QUERY_FAILED for inaccessible tree` | No permission |
| `readTreeFile returns FILE_NOT_FOUND for missing file` | File absent |
| `readTreeFile returns MISSING_COLUMNS for broken provider` | Edge case |
| `readTreeFile returns READ_FAILED for unreadable file` | Permission on file |

> **Note**: Android tests require `AndroidJUnitRunner` and real/emulated device. Not runnable in pure Dart test environment.

---

## Risk Assessment & Regression Prevention

| Risk | Mitigation |
|------|------------|
| Breaking existing v3 imports | New search tries v3 first; existing behavior preserved |
| SAF error message changes breaking Dart mapping | Prefix-based matching (`startsWith`) for error codes |
| Windows local file regression | Local file path unchanged; only search logic modified |
| Hash tracking regression | Hash computed from file content, not filename |
| Performance: multiple file checks | Only 3 versions; local FS stat is fast; SAF called once per version |

---

## Implementation Order

1. **Android**: Fix `readTreeFile` error handling in `MainActivity.kt`
2. **Dart**: Add `_supportedConfigFiles` and `findConfigFile()` in `auto_import.dart`
3. **Dart**: Update `readAutoImportFile()` to use new search logic
4. **Dart**: Update error mapping for new Android error codes
5. **Tests**: Add comprehensive Dart unit tests
6. **Manual verification**: Test v1, v2, v3 configs on Android and Windows

---

## Validation Checklist

- [ ] Export v1 config → auto-import finds it
- [ ] Export v2 config → auto-import finds it
- [ ] Export v3 config → auto-import finds it (existing)
- [ ] Directory with v1+v2+v3 → v3 imported
- [ ] Directory with v1+v2 → v2 imported
- [ ] Empty directory → clear "file not found" message
- [ ] SAF permission denied → clear "permission denied" message
- [ ] SAF query failure → "unable to read directory" (not "file not found")
- [ ] Invalid JSON → "invalid JSON" message
- [ ] Invalid schema → "invalid configuration" with details
- [ ] Failed import → original settings preserved, hash not updated
- [ ] Successful import → hash stored, settings applied
- [ ] App restart with same config → "unchanged" (no re-import)
- [ ] Windows local file import works
- [ ] Android SAF import works
- [ ] Accessibility announcements correct (no duplicates, proper categories)