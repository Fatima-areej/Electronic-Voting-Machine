# Electronic Voting Machine — MASM/Irvine32

A real electronic voting machine for university elections, built entirely in x86 assembly. just raw Win32 syscalls doing the work of a full application: voter registration, one-person-one-vote enforcement, an admin console, a persistent on-disk database, and a full audit trail, all handwritten in MASM.

## What it does
- **Voter registration**: self-service sign-up with a university ID; the system rejects duplicates and assigns a sequential Voter ID
- **Login-gated voting**: the main menu only offers Voter Login/Register, Admin Panel, or Exit — typing an existing Voter ID logs in, pressing Enter with nothing typed registers a new voter; only after logging in does the Cast a Vote option appear
- **Duplicate-vote protection**: each registered voter can cast exactly one vote
- **Admin panel**: password-protected, with lockout after repeated wrong attempts
  - View Results (with automatic winner/tie detection)
  - Reset All Votes (clears tallies for a new round, keeps the voter registry intact)
  - Add / Delete Candidate
  - Export Results to File (on demand)
  - Full Reset — New Election (wipes voters and votes, requires typing `YES` to confirm)
- **Persistence**: candidates, the voter registry, and votes are all saved to disk and reloaded on the next run — nothing resets just because the program restarts
- **Audit trail**: every cast vote is appended as a timestamped line to a log file

## Data files (generated at runtime, not tracked in git)
| File | Contents |
|---|---|
| `candidates.dat` | Candidate list and vote tallies (binary) |
| `voters.dat` | Voter registry: IDs, university IDs, names, voted-status (binary) |
| `results.txt` | Human-readable results report, regenerated on view/export/reset |
| `audit_log.txt` | Timestamped log, one line per vote cast |

These are created automatically on first run (falling back to 3 seed candidates if `candidates.dat` doesn't exist yet). Delete them if you want to start over from a clean slate.

## Requirements
- MASM32 / Irvine32 toolchain (`Irvine32.inc` + `Irvine32.lib`) — see https://kipirvine.com/asm/ for setup instructions and the course library.
- File persistence uses the raw Win32 API (`CreateFile`/`ReadFile`/`WriteFile`) via `SmallWin.inc` and `kernel32.lib`, since this Irvine32 build has no file I/O wrapper of its own.

## Build
Assemble and link `Project.asm` with the Irvine32 environment (e.g. via the course's `make32.bat`), then run the resulting `Project.exe`.
