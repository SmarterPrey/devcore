# 0002 Post-quantum readiness: tasks

Status: Draft (2026-12-23)

Tracking issue: #11

Requirement numbers refer to `requirements.md`. Start after 0001's first three commits are merged to `main`.

## Before starting

- [ ] 1. Look up AgentCore Runtime on AWS's post-quantum readiness list and record the answer (open question 1).
- [ ] 2. Decide open questions 2 to 5, or accept the proposals.

## Inventory (R1, R5.1)

- [ ] 3. Create `security/crypto-inventory.md` from the initial table in `design.md`, with the review date and the status legend.
- [ ] 4. Add a link to its rows from each unit README.
- [ ] 5. Add the six rules for new code to the root README.

## Version floors (R2)

- [ ] 6. Add the `engines` entry and an `.npmrc` with `engine-strict=true` to every unit with a `package.json`.
- [ ] 7. Confirm the adapter's `go.mod` minimum is at or above the Go floor.
- [ ] 8. Add the AWS CLI version assertion to the reusable deploy workflow.
- [ ] 9. Rebuild both server images and confirm `npm ci` passes in each build stage.

## Check (R6, R7)

- [ ] 10. Write `security/check-crypto.sh` with the four groups of checks in `design.md`.
- [ ] 11. Run it on the tree; resolve or annotate every hit.
- [ ] 12. Add it to the scan workflow from 0001 and to the pre-commit instructions.
- [ ] 13. Prove it fails: add a throwaway file that sets a TLS minimum version and one that imports a cryptographic library, confirm both are caught, remove them.

## Tests (R7.2)

- [ ] 14. Confirm whether Node.js accepts a hybrid group name in its key-exchange option; choose the test approach accordingly.
- [ ] 15. Write the handshake test for `mcp-servers/devops-content` and run it inside the built image.
- [ ] 16. Write the handshake test for the adapter in `mcp-servers/github`.
- [ ] 17. Wire both into the units' test commands so the reusable workflow runs them before deploy.

## Verify against AWS (R8, R9)

- [ ] 18. Merge and let the dev stage deploy. `cdk diff` should show a new image for each server and nothing else.
- [ ] 19. Look up one CloudFormation or S3 management event from the workflow run and record its `keyExchange` value.
- [ ] 20. Run the devops-content image once with the list-buckets script and record the event's `keyExchange` value.
- [ ] 21. If task 1 found AgentCore on the list, call a server from a client above its floor and record what CloudTrail shows; otherwise leave the row unconfirmed.
- [ ] 22. Update the inventory statuses from tasks 19 to 21.
- [ ] 23. Confirm no new billable resource exists: no trail, key, or certificate was created.

## Finish

- [ ] 24. Set a reminder for the six-month inventory review.
- [ ] 25. Mark this spec Done.
