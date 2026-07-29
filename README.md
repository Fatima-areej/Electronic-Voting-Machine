# Electronic Voting Machine — MASM/Irvine32

## What it does
- Cast a vote (with duplicate-voter-ID protection)
- Admin panel (password-protected, lockout after repeated wrong attempts)
- Add/delete candidates, reset votes, view results with automatic winner/tie detection

## Requirements
- MASM32 / Irvine32 toolchain (Irvine32.inc + Irvine32.lib) — see https://kipirvine.com/asm/ for setup instructions and the course library.

## Build
Assemble and link `Project.asm` with the Irvine32 environment (e.g. via the course's `make32.bat`), then run the resulting `Project.exe`.
