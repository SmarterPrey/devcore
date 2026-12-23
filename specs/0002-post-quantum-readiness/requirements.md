# 0002 Post-quantum readiness: requirements

Status: Draft (2026-12-23)

Depends on: 0001 (uses its directory layout, unit READMEs, reusable deploy workflow, and `security/` directory). Paths below are the ones 0001 creates.

## Why

A large enough quantum computer would break the public-key cryptography that protects most network traffic today. Two consequences matter for this repository:

- **Traffic recorded now can be decrypted later.** Anything confidential that crosses the network under classical key exchange is exposed from the day it is sent, not from the day the computer exists. This is the urgent half, and the fix (hybrid post-quantum key exchange in TLS) is available now.
- **Signatures can be forged later.** This only matters once the computer exists, so short-lived tokens signed today are not at risk. It is the less urgent half.

"Quantum ready" here means post-quantum cryptography: staying confidential and authentic against that future attacker. It does not mean running workloads on quantum hardware.

The repository's exposure is small. It contains no hand-written cryptography, no keys of its own, and no certificates, and AWS already terminates every TLS connection it serves. The work is to make that true by rule instead of by accident, set the few version floors that turn post-quantum key exchange on, and write down what is and is not covered.

## Principles

- **Use what the cloud provider already does.** Prefer a managed endpoint or a managed key over anything built here.
- **Add no standing cost.** This spec creates no resource that bills monthly.
- **Stay able to change.** An algorithm is a setting someone else manages, never a line of this repository's source.

## Requirements

### R1. A cryptography inventory

As a reader assessing this repository, I want one page that lists every place cryptography protects something, so I can see what is quantum-safe, what is not, and who can fix it.

- R1.1 `security/crypto-inventory.md` has one row per use: the unit, what is protected, the mechanism, who controls it, its post-quantum status, and the action or the event that would trigger a review.
- R1.2 Status is one of: safe, hybrid in use, classical and ours to change, classical and not ours to change, unconfirmed.
- R1.3 Each unit README links to its rows.
- R1.4 The page records the date it was last reviewed. It is reviewed when a unit adds or changes a cryptographic use, and at least every six months.

### R2. Connections this repository opens

- R2.1 Every runtime that opens a TLS connection from this repository's code or workflows is at or above the version where hybrid post-quantum key exchange is on by default.
- R2.2 The floor is enforced where the unit is built, inside the unit, so it still holds when the unit is copied elsewhere.
- R2.3 No unit lowers, pins, or lists TLS versions, cipher suites, or key-exchange groups.

### R3. Connections this repository accepts

- R3.1 No unit terminates TLS itself. A managed AWS endpoint does.
- R3.2 An endpoint type that offers post-quantum key exchange only when configured (a load balancer listener, for example) is configured for it.

### R4. Data at rest

- R4.1 Stored data is encrypted with a 256-bit symmetric key managed by AWS.
- R4.2 A customer managed key is added only where a key policy or a per-key audit trail is needed, and the reason is recorded in the inventory.

### R5. Signatures

- R5.1 Classical signatures this repository relies on but does not produce (identity tokens, CI identity tokens, image digests) are listed in the inventory with what would trigger a change.
- R5.2 Anything this repository signs itself uses a post-quantum signature key held in AWS KMS.
- R5.3 This spec adds no signing. R5.2 binds the first spec that does.

### R6. No cryptography in source

- R6.1 No unit implements a cryptographic primitive or imports a library to do so.
- R6.2 No unit names an algorithm, key size, or curve in source. Where one must be chosen, it is configuration.

### R7. Checked automatically

- R7.1 A check fails the build when a runtime is below its floor (R2.1), when source sets TLS parameters (R2.3), or when source names an algorithm or calls a cryptographic library (R6).
- R7.2 A test in each unit that opens outbound TLS connections proves the built artifact can complete a handshake restricted to a hybrid post-quantum group.
- R7.3 The check runs with the identifier scan from 0001, on every push and pull request.

### R8. Verified once against AWS

- R8.1 For each AWS endpoint a unit calls, one request from the deployed dev stage is confirmed in CloudTrail to have used a hybrid post-quantum key exchange, where CloudTrail reports it.
- R8.2 Where it cannot be confirmed, the inventory says so.

### R9. Cost

- R9.1 The change adds no monthly charge. Verification uses CloudTrail's free event history, not a new trail.

## Out of scope

- Quantum computing services.
- Changing how identity tokens are signed. The identity provider and the CI provider control that.
- Signing the skills catalog or container images. Proposed for the catalog spec, which R5.2 will bind.
- Moving to the next Node.js major version.
- Third-party MCP servers listed in the registries. They are other parties' endpoints.
