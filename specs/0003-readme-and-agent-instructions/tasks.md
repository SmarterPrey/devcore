# 0003 README and agent instructions: tasks

Status: Draft (2026-12-23)

Tracking issue: #12

Requirement numbers refer to `requirements.md`. Done before 0001's restructure: each README is in the part's present directory and moves with it.

## Before starting

- [x] 1. Decide the source file name and where specs live. Decided: `AGENTS.md`, `specs/` at the root, and Claude Code and Copilot as the two tools served (see `design.md`).

## Agent instructions (R4, R5)

- [x] 2. Write `AGENTS.md` from the eight groups in `design.md`, within its limit.
- [x] 3. Write `CLAUDE.md` with the import.
- [x] 4. Write `.github/scripts/sync-agent-instructions.sh`; generate `.github/copilot-instructions.md`.
- [ ] 5. Open the repository in Claude Code and in Copilot and ask each to state the rule about cross-unit paths. Each should answer from the instructions.
- [x] 6. Ignore tool-written state files under `.github/` that are not instructions.

## Root README (R1, R2, R6)

- [x] 7. Move each row of "What leaves the README" into the unit README that owns it; drop what is no longer true.
- [x] 8. Rewrite the root README to the seven sections, within the limits.
- [x] 9. Run every command in it from a fresh clone, exactly as written (R1.4).
- [ ] 10. Read it aloud once. Cut anything that sounds like a form being filled in.

## Unit READMEs (R2, R3)

- [x] 11. Remove any empty or placeholder section from each unit README.
- [x] 12. Amend 0001's design to say its six sections are an order, not a quota.

## Check (R7)

- [x] 13. Write `.github/scripts/check-docs.sh` with the six checks in `design.md`.
- [x] 14. Run it in a workflow, `docs.yml`, and name it in `AGENTS.md`.
- [x] 15. Prove it fails: an empty heading, a broken link, and a hand edit to a generated file should each be caught.

## Finish

- [ ] 16. Have someone who has not seen the repository follow the quick start and say where they hesitated. Fix those places.
- [x] 17. Open an issue for each recommendation from earlier sessions that has no issue yet, and link each spec from the issue that tracks it (R8). Done on 2026-12-23: #9 to #15.
- [ ] 18. Mark this spec Done.
