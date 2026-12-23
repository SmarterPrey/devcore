# 0003 README and agent instructions: tasks

Status: Draft (2026-12-23)

Requirement numbers refer to `requirements.md`. Start after 0001's commit 3, when the unit READMEs exist.

## Before starting

- [x] 1. Decide the source file name and where specs live. Decided: `AGENTS.md`, and `specs/` at the root (see `design.md`).
- [ ] 2. Open the repository in Kiro and try its spec features against `specs/`. If they only work from `.kiro/specs/`, move the specs there with `git mv` and update 0001's layout, the root README, and `AGENTS.md`.
- [ ] 3. Confirm the front matter Kiro expects in an always-included steering file.

## Agent instructions (R4, R5)

- [ ] 4. Write `AGENTS.md` from the seven groups in `design.md`, within its limit.
- [ ] 5. Write `CLAUDE.md` with the import.
- [ ] 6. Write `.github/scripts/sync-agent-instructions.sh`; generate `.github/copilot-instructions.md` and `.kiro/steering/project.md`.
- [ ] 7. Open the repository in each of the three tools and ask it to state the rule about cross-unit paths. Each should answer from the instructions.
- [ ] 8. Ignore tool-written state files under `.github/` and `.kiro/` that are not instructions.

## Root README (R1, R2, R6)

- [ ] 9. Move each row of "What leaves the README" into the unit README that owns it; drop what is no longer true.
- [ ] 10. Rewrite the root README to the seven sections, within the limits.
- [ ] 11. Run every command in it from a fresh clone, exactly as written (R1.4).
- [ ] 12. Read it aloud once. Cut anything that sounds like a form being filled in.

## Unit READMEs (R2, R3)

- [ ] 13. Remove any empty or placeholder section from each unit README.
- [ ] 14. Amend 0001's design to say its six sections are an order, not a quota.

## Check (R7)

- [ ] 15. Write `.github/scripts/check-docs.sh` with the six checks in `design.md`.
- [ ] 16. Add it to the scan workflow and to the pre-commit instructions.
- [ ] 17. Prove it fails: an empty heading, a broken link, and a hand edit to a generated file should each be caught.

## Finish

- [ ] 18. Have someone who has not seen the repository follow the quick start and say where they hesitated. Fix those places.
- [ ] 19. Mark this spec Done.
