# Plan: Flutter Todo List Upgrade — Auth + SQLite Persistence

## Context

Upgrade the single-file, in-memory Flutter todo list app (259 lines, `lib/main.dart`) to a multi-file architecture with SQLite persistence and simulated login authentication. The app currently has 4 passing widget tests. This plan preserves all existing functionality while adding the new layers.

**App**: Flutter 3.44.0, Dart 3.12.0  
**Strategy**: Option A (SQLite) per assignment. SharedPreferences for login session.

---

## RALPLAN-DR Summary (Consensus Mode)

### Principles (3-5)

1. **Minimal architectural disruption** — Add auth and persistence as independent layers on top of the existing TodoPage logic. Do not refactor the filter/sort/display code unless required. The existing 4 widget tests must continue to pass with minimal changes.
2. **Defensive async handling** — Every SQLite operation can fail (closed DB, disk full, schema mismatch). All CRUD paths must show loading state during the operation and error state (SnackBar) on failure. setState after disposal must be prevented via mounted checks.
3. **Single-responsibility file structure** — One concern per file: models, database service, auth service, screens. No state management package; plain service classes with `setState` in widgets is sufficient for this scope.
4. **Testability through dependency injection** — DatabaseHelperBase (abstract class) and AuthService accept their dependencies so widget tests can inject fakes without native plugin coupling. Tests use in-memory fakes, not `sqflite_common_ffi`.
5. **Progressive enhancement** — Implement in layers: model+DB first (verify persistence works), then auth (verify login flow), then refactor the screen (verify routing), then polish. Each layer is independently testable.

### Decision Drivers (Top 3)

| Priority | Driver | Rationale |
|----------|--------|-----------|
| P0 | Assignment mandates SQLite (Option A) | Not Firebase. Eliminates entirely. |
| P0 | Assignment mandates SharedPreferences for session | Not Firebase Auth. Eliminates entirely. |
| P1 | Existing 4 widget tests must pass | Prevents refactor that breaks current behavior. |

### Viable Options

#### Option A (Recommended): Multi-file architecture with service layer

**Structure**: `models/`, `services/`, `screens/` directories. DatabaseHelper and AuthService as injectable classes. TodoPage refactored to use service calls.

| Pros | Cons |
|------|------|
| Clean separation of concerns | More files to navigate |
| Each service independently mockable for tests | Slightly more boilerplate (service class, DI wiring) |
| Production-idiomatic Flutter structure | - |
| Easy to extend (add user model, multi-user later) | - |

#### Option B: Enhanced single-file with extracted inline classes

Keep `main.dart` primary, extract DatabaseHelper and AuthService as top-level classes in the same file.

| Pros | Cons |
|------|------|
| Fewer files | `main.dart` grows to 500+ lines, hurts readability |
| No import restructuring | Harder to test in isolation |
| Faster to implement | Does not meet "multi-file architecture" requirement |

#### Option C: Provider pattern for state management

Add `provider` package, route state changes through ChangeNotifiers.

| Pros | Cons |
|------|------|
| Industry-standard state management | Overengineering for this scope |
| Cleaner state distribution across screens | Assignment does not require it |
| Proper async state handling built-in | Adds learning curve, dependency |

**Decision**: **Option A** — It directly satisfies the multi-file architecture requirement, keeps files at a maintainable size, and makes test injection straightforward. Option B violates the explicit requirement. Option C is technically superior but exceeds the scope and introduces an unnecessary dependency.

---

## ADR: Architecture Decision Record

**Decision**: Multi-file service-layer architecture (Option A above), plain `setState` in widgets.

**Drivers**: 
1. Assignment explicitly requires multi-file architecture
2. Must support async DB operations with loading/error states
3. Must remain testable without native plugin dependencies

**Alternatives considered**: 
- Single-file (rejected: violates multi-file requirement)
- Provider (rejected: overengineering, unnecessary dependency)

**Why chosen**: Option A provides the cleanest path to meeting all requirements while keeping the implementation accessible for an academic assignment. The service layer pattern abstracts SQLite behind a simple interface that can be mocked in tests.

**Consequences**:
- Each screen must handle `FutureBuilder` or manual async state tracking
- Dependency injection is manual (passing services through constructors)
- No reactive state management — widgets must call `setState` after DB operations complete

**Follow-ups**:
- If the app grows beyond 3 screens, consider introducing Provider or Riverpod
- If multi-user support is added, DatabaseHelper needs a `userId` parameter on all queries

---

## Architect Recommendation Disposition

The Architect review (consensus step 3) recommended three surgical fixes. Disposition:

| # | Recommendation | Disposition | Rationale |
|---|---------------|-------------|-----------|
| 1 | Hardcode real password (admin/password) | **Adopted** | `AuthService.login(email, password)` checks against hardcoded credentials. Returns `true`/`false`. Login screen shows "Invalid credentials" SnackBar on failure. This creates a testable failure path while remaining simulated auth. |
| 2 | Extract Preferences interface for AuthService | **Deferred** | SharedPreferences isolation via `setUp`-level mock reset is sufficient for this scope. A formal interface adds a file for marginal benefit in a 2-screen app. Revisit if AuthService gains more than 3 methods. |
| 3 | Startup error boundary | **Adopted** | try-catch around init in `main()`, fallthrough to `ErrorApp` widget with user-facing message (see Step 5). |

---

## Known Gaps (Documented)

- **Schema migration**: No versioning or migration strategy for SQLite schema changes. If columns are added (e.g., `priority`, `due_date`), existing databases will crash with "no such column" errors. Mitigation: during development, uninstall/reinstall the app. Production fix: use `openDatabase(..., version: N, onUpgrade: ...)`.
- **Multi-window / tablet layout**: Login card is optimized for portrait phone. On large tablets it will appear as a narrow card in the center — functional but not optimal.
- **No offline-first sync**: Data is local-only. If future requirements add cloud sync, the entire persistence layer must be revisited.

---

## Work Objectives

1. Add SQLite persistence layer (sqflite) with full CRUD
2. Add login screen with session persistence (SharedPreferences)
3. Add edit task feature (tap -> dialog -> update title)
4. Add logout button that clears session and navigates to login
5. Refactor to multi-file architecture (models/ screens/ services/)
6. Add loading/error states for all async operations
7. Polish UI (Material 3, spacing, consistent theming)
8. Update existing tests + add new tests for all new features

## Guardrails

### Must Have
- [x] SQLite Option A (not Firebase)
- [x] SharedPreferences for login session (not Firebase Auth)
- [x] Existing 4 widget tests continue to pass (with minimal setup updates)
- [x] All DB operations show loading state and handle errors via SnackBar
- [x] Task model gains an `id` field (auto-increment primary key)
- [x] Login validates against hardcoded credentials `admin@example.com` / `admin123`, returns `false` on mismatch (simulated auth)
- [x] Use `Navigator.pushReplacement` / `pushAndRemoveUntil` — no back button to login after auth
- [x] Auto-skip login on relaunch if SharedPreferences has `isLoggedIn = true`
- [x] Logout clears SharedPreferences flag (not SQLite data)

### Must NOT Have
- [x] No Firebase packages (firebase_core, cloud_firestore, firebase_auth)
- [x] No external state management package (Provider, Riverpod, BLoC)
- [x] No real password hashing or security — simulated auth only
- [x] No multi-user data isolation
- [x] No pagination or infinite scroll
- [x] No animations or custom painters beyond basic Material 3 polish
- [x] No breaking changes to Task model's public API that would silently break existing tests

---

## Task Flow — Implementation Sequence

```
Step 1: Dependencies + File Structure
  |  (5 min)
  v
Step 2: Data Layer — Task Model + DatabaseHelper  
  |  (20 min)
  v
Step 3: Auth Layer — AuthService + LoginScreen
  |  (20 min)
  v
Step 4: Core Screen Refactor — TodoPage uses DB + Edit Dialog + Loading States
  |  (30 min)
  v
Step 5: App Wiring — main.dart routing + auto-skip + logout
  |  (15 min)
  v
Step 6: UI Polish — Material 3 theme, spacing, card layout
  |  (15 min)
  v
Step 7: Test Suite — Update existing + add new tests
  |  (20 min)
  v
Step 8: Verification — flutter analyze + flutter test + manual smoke
  |  (10 min)
```

**Total estimated effort**: ~2-2.5 hours  
**Files created**: 7 new files + 4 modified files  
**Complexity**: MEDIUM

---

## Detailed TODOs

### Step 1: Project Setup — Dependencies and File Structure

**Task**: Add sqflite, path, shared_preferences packages. Create directory structure.

**Files to modify**:
- `pubspec.yaml` — add dependencies

**Files to create**:
- `lib/models/task.dart`
- `lib/services/database_helper.dart`
- `lib/services/auth_service.dart`
- `lib/screens/login_screen.dart`
- `lib/screens/todo_page.dart`

**Acceptance Criteria**:
- [x] `flutter pub get` succeeds with three new packages
- [x] Directory structure exists: `lib/models/`, `lib/services/`, `lib/screens/`
- [x] `flutter analyze` shows no errors on the empty file scaffold

**Dependencies to add**:
```yaml
dependencies:
  sqflite: ^2.4.2
  path: ^1.9.0
  shared_preferences: ^2.3.5

dev_dependencies:
  sqflite_common_ffi: ^2.3.4+4   # for widget tests with in-memory SQLite
```

---

### Step 2: Data Layer — Task Model + DatabaseHelper

#### Task Model (`lib/models/task.dart`)

The model gains an `id` field for SQLite primary key. Serialization methods (`toMap`, `fromMap`) enable database round-tripping.

```dart
class Task {
  final int? id;        // null before insert, set by DB auto-increment
  String title;
  bool isDone;
  DateTime createdAt;

  Task({
    this.id,
    required this.title,
    this.isDone = false,
    DateTime? createdAt,
  }) : createdAt = createdAt ?? DateTime.now();

  Map<String, dynamic> toMap() => {
    if (id != null) 'id': id,
    'title': title,
    'is_done': isDone ? 1 : 0,
    'created_at': createdAt.toIso8601String(),
  };

  factory Task.fromMap(Map<String, dynamic> map) => Task(
    id: map['id'] as int?,
    title: map['title'] as String,
    isDone: (map['is_done'] as int) == 1,
    createdAt: DateTime.parse(map['created_at'] as String),
  );
}
```

**Key decisions**:
- `is_done` stored as INTEGER (0/1) — SQLite has no boolean
- `created_at` stored as ISO 8601 TEXT string — portable, readable
- `id` is nullable; set by database auto-increment

#### DatabaseHelperBase — Abstract Interface (`lib/services/database_helper.dart`)

An abstract class defining the database contract, enabling test injection:
```dart
abstract class DatabaseHelperBase {
  Future<void> initDatabase();
  Future<int> insertTask(Task task);
  Future<List<Task>> getTasks();
  Future<int> updateTask(Task task);
  Future<int> deleteTask(int id);
}
```

#### DatabaseHelper — SQLite Implementation (`lib/services/database_helper.dart`)

Concrete implementation of `DatabaseHelperBase` using sqflite. Accepts an optional `Database?` for injection in tests. When a `Database?` is injected via constructor, `initDatabase()` returns immediately without calling `openDatabase()`.

**Schema**:
```sql
CREATE TABLE tasks (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL,
  is_done INTEGER NOT NULL DEFAULT 0,
  created_at TEXT NOT NULL
)
```

**Public API**:
- `Future<void> initDatabase()` — open/create database
- `Future<int> insertTask(Task task)` — returns inserted row id
- `Future<List<Task>> getTasks()` — returns all tasks ordered by id desc
- `Future<int> updateTask(Task task)` — returns affected rows
- `Future<int> deleteTask(int id)` — returns affected rows

**Error handling**: All public methods wrap operations in try-catch. Errors are rethrown as descriptive exceptions. The widget layer catches and shows SnackBars.

**Acceptance Criteria**:
- [x] `initDatabase()` creates `tasks` table when called first time
- [x] `insertTask` persists a task and returns its auto-increment id
- [x] `getTasks` returns all previously inserted tasks
- [x] `updateTask` modifies title and is_done for the matching id
- [x] `deleteTask` removes the row with the given id
- [x] Data survives app close (verifiable by running the app)

---

### Step 3: Auth Layer — AuthService + LoginScreen

#### AuthService (`lib/services/auth_service.dart`)

A service managing login session via SharedPreferences.

**Public API**:
- `Future<void> init()` — initialize SharedPreferences
- `Future<bool> isLoggedIn()` — check stored session
- `Future<bool> login(String email, String password)` — validate credentials, save session if valid
- `Future<void> logout()` — clear `isLoggedIn` flag

**Key decisions**:
- Simulated auth with hardcoded credentials: email `admin@example.com`, password `admin123`
- `login()` returns `true` on match, `false` on mismatch — provides a testable failure path
- `isLoggedIn` stored as bool in SharedPreferences
- On successful `login()`, save `true`; on `logout()`, remove the key
- `isLoggedIn()` returns `false` if key is absent

#### LoginScreen (`lib/screens/login_screen.dart`)

A StatefulWidget with email and password fields, validation, and login button.

**Layout**:
- Centered card layout on all screen sizes
- Email TextField with email keyboard type and validation (non-empty)
- Password TextField with obscured text and validation (non-empty)
- Login button (ElevatedButton, full width)
- Error messages below fields (standard Flutter FormField validation)
- Loading state: button shows CircularProgressIndicator while processing

**Flow**:
1. User enters email and password
2. Taps Login
3. Validation: both fields must be non-empty (inline error messages)
4. On valid input, set `_isLoggingIn = true` (show CircularProgressIndicator on button)
5. Check `mounted` before calling `setState` after any async gap
6. `await AuthService.login()`, then `Navigator.pushReplacement` to TodoPage
7. After navigation, `AuthService.isLoggedIn()` returns true

**Acceptance Criteria**:
- [x] Empty email field shows "Email is required" error
- [x] Empty password field shows "Password is required" error
- [x] Invalid credentials (wrong email/password) shows "Invalid credentials" SnackBar
- [x] Valid credentials (`admin@example.com` / `admin123`) navigates to TodoPage
- [x] Login button shows loading indicator during processing
- [x] After successful login, `isLoggedIn()` returns true

---

### Step 4: Core Screen Refactor — TodoPage with DB Operations

#### Move TodoPage to `lib/screens/todo_page.dart`

The existing TodoPage logic is moved from `lib/main.dart` to `lib/screens/todo_page.dart`. All operations become async.

**Constructor**: Accept `DatabaseHelperBase` and `AuthService` as parameters (dependency injection via abstract type).

**Changes from current code**:
- `_tasks` list loaded from `DatabaseHelper.getTasks()` in `initState()`
- `_addTask()` becomes async: `insertTask` then reload list
- `_toggleTask()` becomes async: `updateTask` then reload list
- `_deleteTask()` becomes async: `deleteTask` then reload list
- `_editTask()` (new): show dialog, `updateTask` then reload list
- Add `_isLoading` state flag for initial load
- Add `_isProcessing` bool flag (disables action buttons during any DB operation to prevent double-tap races)
- Wrap all operations in try-catch; show SnackBar on error
- Check `mounted` before calling `setState` after async gap
- Use `ListView.builder` with `key: Key('task_${task.id}')` on ListTile to preserve scroll position across list reloads

#### Edit Task Dialog

A new `_showEditDialog(Task task)` method that:
1. Shows an AlertDialog with a pre-filled TextFormField
2. Validates non-empty title
3. On confirm: calls `DatabaseHelper.updateTask()` with new title
4. On cancel: no-op

The dialog is triggered by tapping a ListTile (onTap handler).

#### Logout Button

Add a logout IconButton in the AppBar actions. On tap:
1. Show confirmation AlertDialog ("Are you sure you want to logout?")
2. On confirm: `AuthService.logout()`, clear task list, navigate to LoginScreen
3. Use `Navigator.pushAndRemoveUntil` to clear the navigation stack

**Acceptance Criteria**:
- [x] Tasks load from SQLite on screen init (shows loading indicator while loading)
- [x] Add task writes to SQLite and refreshes the list
- [x] Toggle task writes to SQLite and refreshes the list
- [x] Delete task removes from SQLite and refreshes the list
- [x] Edit dialog opens on tap, updates title on confirm, no-op on cancel
- [x] Loading state shown during initial DB load
- [x] Error SnackBar shown on DB operation failure
- [x] Buttons disabled during processing (prevents double-add)
- [x] Logout confirmation dialog appears on logout tap
- [x] Logout clears session and navigates to login (back button exits app)

---

### Step 5: App Wiring — `main.dart` Routing

Rewrite `lib/main.dart` to handle the auth gating logic.

**Structure**:
```dart
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final authService = AuthService();
  final databaseHelper = DatabaseHelper();
  try {
    await authService.init();
    await databaseHelper.initDatabase();
  } catch (e) {
    runApp(ErrorApp(error: e.toString()));
    return;
  }
  runApp(MyApp(authService: authService, databaseHelper: databaseHelper));
}
```

**ErrorApp**: A minimal MaterialApp showing a user-facing error message with "Please restart the app" text if DB or SharedPreferences init fails. Prevents white-screen crash on launch.

**MyApp routing**:
- On launch, check `AuthService.isLoggedIn()`
- If logged in: start at TodoPage (skip login)
- If not logged in: start at LoginScreen
- Use a `_isLoading` flag to show a brief loading/checking state while reading SharedPreferences

**Acceptance Criteria**:
- [x] `flutter run` shows login screen on first launch
- [x] After login, app shows TodoPage
- [x] Force-kill and relaunch: app skips login, goes straight to TodoPage
- [x] After logout: app shows login screen on next launch

---

### Step 6: UI Polish — Attractive Design

Apply consistent Material 3 theming across the app.

**Theme** (in `main.dart`):
- Use `ColorScheme.fromSeed(seedColor: Color(0xFF6750A4))` (Material 3 default purple)
- Set `useMaterial3: true`
- Apply `filledButtonTheme` for primary buttons
- Consistent border radius on cards

**Login Screen**:
- Centered `Card` with 16dp padding
- App logo/icon at top (use Flutter's built-in Icons.task icon)
- Clean spacing between fields (16dp gaps)
- Full-width elevated button

**TodoPage** (was TodoPage):
- AppBar with title and logout icon button
- Add task row with slightly rounded TextFormField (OutlinedInputBorder, radius 12)
- ListTile cards with rounded corners, elevation on hover
- Empty states with centered icon + text (keep existing empty states, style them)
- Summary bar styled with subtle background

**Acceptance Criteria**:
- [x] Material 3 enabled, consistent color scheme throughout
- [x] Login card is centered, clean, with proper padding
- [x] Task list items have consistent spacing and rounded corners
- [x] Empty states are visually styled (icon + message)
- [x] No visual regressions on mobile form factor

---

### Step 7: Test Suite — Update Existing + Add New

#### Update existing tests (`test/widget_test.dart`)

The 4 existing tests create `MyApp` directly. After Step 5, `MyApp` requires `AuthService` and `DatabaseHelper` parameters. Update the test setup:

```dart
// In test setup, create services and inject into MyApp
// Use sqflite_common_ffi for in-memory database
// AuthService with mocked SharedPreferences
```

**Strategy**: Use `sqflite_common_ffi` for in-memory database in tests. For SharedPreferences, call `SharedPreferences.setMockInitialValues({})` in every test's `setUp` (NOT `setUpAll`) to prevent state leakage between tests.

**Changes to existing tests**:
1. Import `sqflite_common_ffi`
2. Call `sqfliteFfiInit()` in `setUpAll`
3. Create `DatabaseHelper` with in-memory database
4. Create `AuthService` with mocked preferences
5. Inject into `MyApp`
6. The 4 test scenarios should work identically (add, toggle, delete, validation)

#### New tests to add

1. **Login validation** — Widget test for LoginScreen:
   - Empty fields show errors
   - Valid credentials navigate to TodoPage

2. **Edit task** — Widget test:
   - Tap task -> dialog appears
   - Update title -> title changes in list
   - Cancel -> title unchanged

3. **Persistence** — Unit test for DatabaseHelper:
   - Insert -> read -> verify data matches
   - Update -> read -> verify changed
   - Delete -> read -> verify removed

4. **Auth session** — Unit test for AuthService:
   - Login -> isLoggedIn returns true
   - Logout -> isLoggedIn returns false
   - Fresh session -> isLoggedIn returns false
   - App restart with persisted session: `setMockInitialValues({'isLoggedIn': true})` → `isLoggedIn()` returns `true` without re-entering credentials (auto-skip behavior)

**Integration test** (optional, manual): 
- Launch app -> login -> add tasks -> restart -> verify persistence

**Acceptance Criteria**:
- [x] Original 4 test scenarios still pass (with updated setup)
- [x] Login validation test: empty fields show errors
- [x] Login success test: valid inputs navigate to TodoPage
- [x] Edit task test: dialog opens, title updates on confirm
- [x] DatabaseHelper unit tests: insert/update/delete round-trip correctly
- [x] AuthService unit tests: login state transitions work
- [x] `flutter test` passes with all tests green

---

### Step 8: Verification

**Automated checks**:
- [x] `flutter analyze` — zero errors, zero warnings
- [x] `flutter test` — all tests pass (existing 4 + new tests)
- [x] `flutter run` (simulator/device) — app launches without crashes

**Manual smoke test**:
1. Launch app — see login screen
2. Try empty fields — validation errors appear
3. Enter email + password — navigates to todo page
4. Add 3 tasks — visible in list, correct count
5. Toggle a task — strikethrough appears, completed count updates
6. Tap a task — edit dialog opens, title updates on confirm
7. Delete a task — removed from list, count decreases
8. Apply filter/sort — list filters and sorts correctly
9. Tap logout — confirmation dialog, then login screen
10. Kill app, relaunch — auto-skip login, tasks still present

---

## Critical Files (New and Modified)

| File | Status | Purpose |
|------|--------|---------|
| `lib/main.dart` | **Modified** | App entry with service init, auth-routing gating |
| `lib/models/task.dart` | **New** | Task model with SQLite serialization (+id field) |
| `lib/services/database_helper.dart` | **New** | Singleton SQLite service, CRUD operations |
| `lib/services/auth_service.dart` | **New** | SharedPreferences login session manager |
| `lib/screens/login_screen.dart` | **New** | Email+password form, validation, login flow |
| `lib/screens/todo_page.dart` | **New** | Refactored from main.dart, uses DB + edit + logout |
| `pubspec.yaml` | **Modified** | +sqflite, +path, +shared_preferences, +sqflite_common_ffi (dev) |
| `test/widget_test.dart` | **Modified** | Updated setup for DI, new test cases added |
| `analysis_options.yaml` | **Unchanged** | No changes needed |

---

## Open Questions

Persisted to `.omc/plans/open-questions.md` for tracking.

---

## Success Criteria

1. All 5 functional requirements implemented (Login, SQLite Persistence, Edit Task, Logout, Attractive UI)
2. All 4 original widget tests passing with minimal changes
3. All new tests passing (login validation, edit task, DB CRUD, auth session)
4. `flutter analyze` clean
5. User confirms: login flow, persistence, edit, logout all work correctly on a device/simulator
