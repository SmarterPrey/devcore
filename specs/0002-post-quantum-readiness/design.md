# 0002 Post-quantum readiness: design

Status: Draft (2026-12-23)

## What the repository does today

A scan of the infrastructure code, container builds, and workflows found five kinds of cryptographic use and no cryptographic code.

- **Three S3 buckets**, each with AWS-managed AES-256 encryption, TLS required by bucket policy, and versioning.
- **One CloudFront distribution** in front of the Kiro allow-list bucket, HTTPS only.
- **Two MCP servers on AgentCore Runtime.** AgentCore terminates TLS; the containers listen on plain HTTP inside it. Callers authenticate with IAM request signing or with a token from the registry's identity pool.
- **Outbound calls:** the devops-content server calls S3 through the AWS SDK for JavaScript; the workflows call AWS through the AWS CLI and the CDK; the GitHub server calls GitHub's API.
- **Runtimes:** Node.js is pinned to major version 22 in six workflows and one container build, with no minor floor. The GitHub server's adapter builds with Go 1.27.

No KMS keys, certificates, custom domains, load balancers, or secrets exist in the tree.

## Initial inventory

This table becomes the first version of `security/crypto-inventory.md`.

| Unit | Protects | Mechanism | Controlled by | Status | Action or review trigger |
|---|---|---|---|---|---|
| `mcp-servers/devops-content` | Notes at rest | S3, AWS-managed AES-256 | AWS | Safe | None |
| `infra/kiro-enterprise-config` | Allow-list at rest | S3, AWS-managed AES-256 | AWS | Safe | None |
| `infra/kiro-usage-logging` | Prompt logs and activity reports at rest | S3, AWS-managed AES-256 | AWS | Safe | None; see open question 2 |
| `infra/kiro-enterprise-config` | Allow-list in transit to clients | CloudFront TLS | AWS; client picks the group | Hybrid offered | None. CloudFront offers hybrid key exchange on every policy. |
| `mcp-servers/devops-content` | Notes in transit from S3 | AWS SDK for JavaScript on Node.js | This repo (runtime version) | Classical and ours to change | Set the Node.js floor (R2) |
| All units | Deploy traffic to AWS | AWS CLI and CDK on the CI runner | This repo (runtime version) and the runner image | Classical and ours to change | Set the Node.js floor; assert the CLI version |
| `mcp-servers/*` | Requests in transit to the servers, including callers' GitHub tokens | AgentCore Runtime endpoint TLS | AWS | Unconfirmed | Check AWS's readiness list; verify (R8) |
| `infra/kiro-usage-logging` | Logs in transit into the bucket | The Kiro service writing to S3 | AWS | Unconfirmed | Not this repo's client; record only |
| `mcp-servers/github` | Calls to the GitHub API | TLS from the upstream server binary | Upstream project and GitHub | Classical and not ours to change | Review on each upstream image upgrade |
| `mcp-servers/*`, `infra/registries` | Caller identity | Tokens signed by the identity pool | AWS | Classical and not ours to change | Short-lived, so no exposure today. Review when the provider offers post-quantum signing. |
| `infra/github-oidc` | Workflow identity | Tokens signed by the CI provider | The CI provider | Classical and not ours to change | As above |
| `mcp-servers/*`, IAM callers | Request authenticity | IAM request signing (symmetric) | AWS | Safe | None |
| `mcp-servers/github` | Base image integrity | SHA-256 digest pins | This repo | Safe | None |

The row that matters most is the AgentCore endpoint: it carries the only secret that transits this system (a caller's GitHub token), and its support for hybrid key exchange is the one thing this scan could not confirm.

## Version floors

AWS documents where hybrid post-quantum key exchange becomes the default in each client:

| Client | Floor | Used by |
|---|---|---|
| Node.js | 22.20 (or 24.9 on the next major) | Every CDK app, the devops-content server, the workflows |
| Go | 1.24 | The GitHub server's adapter (already 1.27) |
| AWS CLI v2 on Linux | 2.34.54 | Workflow steps that call `aws` |

### Enforcing the Node.js floor inside each unit

Each unit's `package.json` declares `"engines": { "node": ">=22.20" }`, and a `.npmrc` beside it sets `engine-strict=true`. `npm ci` then refuses to install on an older runtime.

That one mechanism covers every place a unit is built: a developer's machine, the workflow, and both stages of the devops-content container build, which each run `npm ci`. It also travels with the unit when someone copies it out, which a setting in this repository's workflows would not.

The workflows keep requesting major version 22, which resolves to the latest release. The reusable deploy workflow from 0001 is the single place that request lives.

### Go and the AWS CLI

- The adapter's `go.mod` states a minimum of 1.24 or later. The pinned builder image is already newer.
- The AWS CLI comes with the hosted runner image. The reusable workflow prints its version and fails below the floor, so a runner image change cannot silently regress it.

## What needs no change

- **CloudFront.** Hybrid key exchange is on for every existing security policy at no cost. The distribution's current policy stays.
- **S3 encryption.** 256-bit symmetric encryption is not weakened in a way that matters; AWS-managed keys cost nothing.
- **TLS termination.** Nothing here terminates TLS, and R3.1 keeps it so. If a load balancer is ever added, its listener takes a post-quantum security policy, which AWS offers at no charge but does not apply by default.

## Rules for new code

These go in the root README's contributing section and are what the check enforces.

1. Do not terminate TLS in a container. Put a managed endpoint in front.
2. Do not set a TLS version, cipher list, or key-exchange group anywhere. Defaults are what get upgraded.
3. Do not import a cryptographic library or call the runtime's cryptographic module. If something must be hashed for a non-security reason (a cache key), say so in a comment the check recognizes.
4. Encrypt at rest with AWS-managed keys. Add a customer managed key only with a recorded reason.
5. If something must be signed, use a KMS key with a post-quantum signature key spec, and record it in the inventory.
6. Add an inventory row in the same change that adds a cryptographic use.

## The check

`security/check-crypto.sh`, run by the same workflow as 0001's identifier scan and usable as a pre-commit hook.

- **Runtime floors:** every unit `package.json` has the `engines` entry and an `.npmrc` with `engine-strict`; every `go.mod` is at or above the Go floor.
- **TLS parameters in source:** patterns for the options that set protocol versions, cipher lists, and groups in Node.js, Go, and CDK constructs, with CloudFront's minimum protocol version allowed.
- **Cryptography in source:** imports of the Node.js and Go cryptographic packages and common third-party ones, and a list of algorithm names. An allow comment exempts a single line and must state a reason.
- **Infrastructure:** a pattern check that every bucket construct sets encryption and requires TLS, and that any load balancer listener names a post-quantum policy.

Pattern checks are approximate. They are cheap, need no new dependency, and catch the cases that matter here; a policy-as-code tool is the next step only if the pattern list grows unmanageable.

## Tests

One test per unit that opens outbound TLS connections, living in the unit's `test/` directory per 0001's convention.

- **`mcp-servers/devops-content`:** a script, run inside the built image, opens a TLS connection to the regional S3 endpoint while offering only a hybrid post-quantum group. Offering only that group means the handshake succeeds if and only if both sides support it. It needs no credentials and sends no request.
- **`mcp-servers/github`:** the same test in Go for the adapter's runtime. The adapter itself makes no outbound TLS call, so this guards the floor, not a live path.

Whether Node.js accepts a hybrid group name in its existing key-exchange option needs confirming during implementation; if it does not, the test shells out to a TLS client in a test-only image layer.

## Verifying against AWS

CloudTrail records the negotiated key exchange in each event's `tlsDetails.keyExchange` for the services that report it. A hybrid group name there is the proof; a classical curve name means the client is below its floor.

The free event history holds management events only. Reading an object from S3 is a data event and would need a paid trail, so verification uses a management call made by the same runtime:

- **From the runner:** the workflows already call CloudFormation and S3 management APIs. Look up one such event after a dev deploy.
- **From the devops-content image:** run the image once with a one-line script that lists buckets, using a role allowed to do only that, and look up the event.
- **AgentCore endpoint:** check AWS's published post-quantum readiness list first. If AgentCore invocation events report `keyExchange`, look one up after calling a server from a client at or above its floor; otherwise record the row as unconfirmed.

## Cost

| Item | Monthly cost |
|---|---|
| Version floors, check, tests, inventory | None |
| CloudTrail event history lookups | None |
| CloudFront, S3, and AgentCore hybrid key exchange | None |
| A KMS signing key, if a later spec adds signing | About one US dollar per key, plus requests |

## Risks

- **A build breaks on an old local Node.js.** Intended. The error names the required version.
- **A network device drops large handshakes.** Hybrid key exchange makes the first TLS message larger, and some corporate proxies mishandle it. If a contributor's deploy fails at the handshake, that is the cause. Do not disable the group in the repository; the fix belongs on the network.
- **The runner image regresses the AWS CLI.** The version assertion catches it.
- **The check misses a case.** It is pattern-based. The inventory review in R1.4 is the backstop.

## Open questions

1. **Is the AgentCore Runtime endpoint on AWS's post-quantum readiness list?** Not confirmed by this spec. It decides the status of the most important inventory row.
2. **Should the usage-logging bucket get a customer managed key?** It holds the most sensitive data here. AWS-managed AES-256 is already quantum-safe, so a KMS key would add access control and audit, not quantum protection, at about a dollar a month. Proposed: no, under this spec; revisit as an access-control question.
3. **Move CloudFront to its TLS 1.3-only policy?** It would stop clients from negotiating TLS 1.2, where no post-quantum group exists, but a TLS 1.3 client can still choose a classical group, so it does not force post-quantum. It could also lock out an older Kiro client. Proposed: no.
4. **Sign the skills catalog with a post-quantum KMS key?** A good demonstration and cheap, but it adds a standing resource and a verification story. Proposed: defer to the catalog spec.
5. **Node.js 22 or 24?** Version 22 leaves maintenance in April 2027. The floor works on either. Proposed: keep 22 here and move majors in its own change.

## Sources

AWS documentation consulted on 2026-12-23:

- AWS SDKs and Tools Reference Guide, "Enabling hybrid post-quantum TLS" (runtime floors).
- Amazon S3 User Guide, "Using hybrid post-quantum TLS with Amazon S3" (CloudTrail `keyExchange` values).
- AWS What's New, September 2025: CloudFront hybrid post-quantum key establishment on all security policies.
- AWS What's New, November 2025: post-quantum TLS policies for Application and Network Load Balancers.
- AWS KMS Developer Guide, "Post-quantum keys in AWS KMS" (ML-DSA key specs).
- AWS Post-Quantum Cryptography migration page (verification guidance).
