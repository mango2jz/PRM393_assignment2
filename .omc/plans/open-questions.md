# Open Questions

## todo-list-upgrade-auth-sqlite - 2026-06-25

All questions resolved during ralplan consensus review (2 rounds):

- [x] **Login credentials**: Finalized as hardcoded `admin@example.com` / `admin123` (from: "any non-empty" — changed per Architect recommendation #1)
- [x] **Edit dialog scope**: Title editing only; completion toggling via existing icon button
- [x] **File structure**: `lib/models/`, `lib/services/`, `lib/screens/`
- [x] **sqflite in tests**: `sqflite_common_ffi` for in-memory database, `setUp`-level SharedPreferences mock reset
- [x] **Logout behavior**: Only SharedPreferences session cleared; SQLite data preserved
- [x] **Loading on cold start**: Loading indicator shown during DB init; ErrorApp screen if init fails
- [x] **Password complexity**: Minimum 1 character (academic scope)
- [x] **Login throttling**: None (academic scope)
- [x] **Task title limit**: 500 characters (validated in UI + TEXT column)
