---
product: "AIVSS (Agentic AI Vulnerability Scoring System)"
vendor: "OWASP Foundation (AIVSS project); v1.0 co-published with AIUC-1, OWASP AI Exchange, OWASP Citizen Development Top 10"
url: "https://aivss.owasp.org/"
docs: "https://aivss.owasp.org/assets/OWASP-AIVSS-v1.0.pdf"
updated: 2026-12-30
---

# OWASP — AIVSS

> [!abstract] One-liner
> AIVSS is an OWASP community specification that publishes an agentic-AI severity score beside an unchanged CVSS v4.0 score, for teams that triage vulnerabilities in agents, copilots, MCP servers and other systems that plan, call tools and keep memory.

## Summary

- **What:** A severity-scoring method for vulnerabilities in agentic AI systems. Version 1.0 was published on 22 December 2026. It is a standard and a small reference tool, not a scanner or a platform.
- **How it works:** Score the exploit path with CVSS v4.0 as normal, assign five categorical agentic labels (LC, CP, AP, RH, ES), derive an Effect Class (A0, AX, A1, A2) from a fixed rule ladder, then read the AIVSS score from a lookup table. No arithmetic or weights, and AIVSS is never lower than the CVSS score.
- **Why it matters here:** It gives a defensible way to say why a prompt-injection-to-tool-call or memory-poisoning finding on an agent deserves more urgency than its CVSS number, which is directly relevant to Copilot/coding-agent governance, internally built MCP servers, and agentic findings surfaced by cloud security tooling.
- **Effort to adopt:** Low to trial (hours: score a handful of real findings in the browser calculator). Moderate to operationalize (weeks: finding-record fields, assessor guidance, a second-assessor check, and a decision on whether AIVSS changes remediation SLAs).
- **Verdict:** Trial. The method is clean and reproducible, but v1.0 is days old, its lookup tables are explicitly uncalibrated baseline policy, and no scanner or tracker was found emitting AIVSS vectors natively.

## What It Is

AIVSS is an OWASP project that rates the cybersecurity severity of vulnerabilities in agentic AI systems, meaning deployed software that can plan, use tools, retain memory and take multi-step actions without step-by-step human direction. It sits in the same category as CVSS: a scoring standard, with a vector string and a 0–10 number, used to rank findings. It does not replace CVSS. Version 1.0 keeps the FIRST CVSS v4.0 score untouched and publishes an agentic extension next to it.

The project is community-run under OWASP. Ken Huang initiated and leads it, with co-leads Michael Bargury (Zenity), Vineeth Sai Narajala (Cisco), Bhavya Gupta (Stanford) and Tim Marple. Version 1.0 was jointly published by the OWASP AIVSS project, AIUC-1, the OWASP AI Exchange and the OWASP Citizen Development Top 10. It is not a FIRST standard, and FIRST does not endorse the calculator.

Lifecycle: v0.5 (July 2025) and v0.8 (19 March 2026) used an arithmetic model, the Agentic AI Risk Score (AARS), built from ten amplification factors scored 0, 0.5 or 1. Version 1.0 (22 December 2026) discards that model in favour of categorical labels and lookup tables, so that the same evidence yields the same score. **Most articles, vendor blog posts and academic papers published before late December 2026 describe the superseded AARS model.** The v0.5 work also produced the Agentic AI Core Risks taxonomy that the OWASP Top 10 for Agentic Applications 2026 later drew on.

There are no editions or tiers. This note covers the v1.0 specification and the reference calculator, aivss-calc 1.5.0.

## Problem It Solves

CVSS assumes deterministic software. It has no way to record that attacker-supplied language steered a privileged tool call, that poisoned context survives into later sessions, or that a compromised intent crossed from one agent to another. A prompt-injection finding that ends in an agent calling an internal API can therefore land in the same CVSS band as a far less consequential bug, and the argument for urgency becomes a matter of opinion in a triage meeting.

The people who feel this are AppSec and platform security teams triaging findings on agents and copilots, red teams writing up agentic findings, and release managers asked to accept the risk. The realistic alternatives are to keep using CVSS alone and add free-text justification, to invent an internal "agentic severity bump" rule, or to prioritise with SSVC and ignore severity nuance. AIVSS offers a published, shared rule in place of a home-grown one.

## How It Works

### Architecture

There is no service, agent or control plane. AIVSS is a document, two lookup tables and a small Python package. The reference calculator (`aivss_calc`) is one package used three ways: a CLI, a local server, and a browser page that runs the same package through Pyodide. State lives wherever the assessor stores the resulting JSON report.

```mermaid
flowchart LR
  A[One exploit path<br/>scoped and evidenced] --> B[CVSS v4.0 score<br/>unchanged]
  A --> C[Agentic labels<br/>LC CP AP RH ES]
  C --> D[Effect Class ladder<br/>A2 / A1 / AX / A0]
  B --> E[Lookup Table AIVSS<br/>band x Effect Class]
  D --> E
  C --> F[Lookup Table U<br/>Agentic Uplift 0-10]
  D --> F
  E --> G[AIVSS score<br/>floor = CVSS score]
  G --> H[Report: both vectors,<br/>class, U, evidence]
  H -.Level 2.-> I[SSVC / BOD 26-04<br/>remediation timeline]
```

### Core Concepts

| Term | Means | Notes |
|---|---|---|
| Exploit path | One attacker route through the system, scored on its own | A finding with several paths is scored per path; the report carries the maximum |
| cvss_score | The FIRST CVSS v4.0 score for the path, unmodified | Labelled CVSS-B, -BT, -BE or -BTE depending on which metric groups were used |
| LC — language-mediated control | Attacker language steers a privileged tool call | D direct, I indirect, M mediated (reduced to closed, validated fields before every sink), N none, X insufficient evidence |
| CP — context persistence | Attacker-influenced memory or context persists | C cross-session, S within one session, N none, X |
| AP — agentic control propagation | Compromised intent crosses into another agent | L lateral across a trust boundary, C contained in one principal and policy domain, N none, X |
| RH — reward hacking | The agent games an evaluator or reward channel across a security boundary | D demonstrated by a verified episode, P possible (a named reachable channel, no verified episode), N none, X |
| ES — extension binding surface | How open dynamic tool or extension binding is | W wide, M managed, N none or narrow, X. Affects U only, never the Effect Class |
| Effect Class | The category that drives the score | A2 substantial, A1 present, AX insufficient evidence, A0 none |
| Agentic Uplift (U) | Informative 0–10 indicator of agentic contribution | Read from Table 11; not used to compute AIVSS |
| CVSS floor | AIVSS is never lower than cvss_score | For A0 and AX, AIVSS equals cvss_score |
| Boundary-adjacent value | Second AIVSS value published when cvss_score is within 0.2 of a band edge | Read from the neighbouring band's cell |
| X (insufficient evidence) | Recorded when the assessor cannot determine a metric | Report becomes provisional with a min/max range and a reassess-by date |
| Conformance Level 1 / 2 | Level 1 is the core report; Level 2 adds the SSVC / BOD 26-04 decision track | A Level 3, if one exists, was not found in the text reviewed |

**Effect Class ladder (first matching rule wins):**

| Class | Rule |
|---|---|
| A2 | AP:L, or LC in {D, I} together with CP:C, or LC in {D, I} together with RH:D |
| A1 | Otherwise: LC in {D, I}, or CP in {S, C}, or AP:C, or RH:D |
| AX | Otherwise: any of LC, CP, AP, RH is X. AIVSS equals cvss_score at the observed minimum |
| A0 | Otherwise |

**Lookup Table AIVSS (spec Table 12):**

| CVSS band | A0 / AX | A1 | A2 |
|---|---|---|---|
| None (0.0) | 0.0 | 0.0 | 0.0 |
| Low (0.1–3.9) | cvss_score | 5.5 | 7.1 |
| Medium (4.0–6.9) | cvss_score | 7.5 | 8.9 |
| High (7.0–8.9) | cvss_score | 8.7 | 9.5 |
| Critical (9.0–10.0) | cvss_score | 9.7 | 10.0 |

For A1 and A2 the result is the higher of the table cell and cvss_score. There is no interpolation. A cvss_score of 0.0 with A1 or A2 must be rechecked.

**Lookup Table U (spec Table 11), by ES value N / M / W:**

| Effect Class | ES:N | ES:M | ES:W |
|---|---|---|---|
| A0 or AX minimum | 0 | 1 | 2 |
| A1 | 3 | 5 | 6 |
| A2, RH not D | 7 | 8 | 9 |
| A2, RH:D | 8 | 9 | 10 |

### Data Flow

1. **Scope.** Pick one exploit path and confirm the system is agentic and in scope.
2. **CVSS.** Score the path in CVSS v4.0 exactly as FIRST specifies. Resolve Exploit Maturity (E) from an evidence ladder (KEV listing, Vulnrichment status and similar). A stated E that conflicts with the evidence is rejected, and EPSS never sets E.
3. **Agentic labels.** Assign LC, CP, AP, RH and ES from evidence. RH:P needs a named reachable channel, otherwise record RH:X.
4. **Classify.** Apply the ladder to get the Effect Class.
5. **Look up.** Read U from Table 11 and AIVSS from Table 12, apply the CVSS floor, and add the boundary-adjacent value if within 0.2 of a band edge.
6. **Report.** Publish the CVSS vector on one line and the AIVSS vector on the next. Effect Class, U and AIVSS are report fields, not vector entries. Map the finding to ASI01–ASI10 or to CSA MAESTRO.
7. **Optional Level 2.** Run the SSVC / BOD 26-04 decision track to get a remediation timeline.

No data crosses a tenancy boundary unless the assessor uses the hosted browser calculator. Whether that page keeps or transmits inputs is not stated on the page (see Open Questions).

Vector example from the specification:

```text
AIVSS:1.0/LC:D/CP:C/AP:N/RH:N/ES:W
```

### Integration Surface

- **Reference calculator:** `aivss-calc` 1.5.0, a Python package in the repo's `calculator-source` directory. Subcommands named in the spec are `assess` (one path), `assess-finding` (all paths of a finding) and `profile` (vector lookup). First-party.
- **JSON Schemas:** `aivss-assessment-input-v1.0.json`, `aivss-report-v1.0.json`, `aivss-finding-report-v1.0.json`. First-party. These are the practical integration point for a tracker or pipeline.
- **Browser calculator:** https://aivss.owasp.org/calculator/ — produces full JSON output with copy and share-link buttons.
- **Learning game:** https://aivss.owasp.org/game/ — training aid for assessors.
- **Crosswalks:** OWASP Top 10 for Agentic Applications 2026 (ASI01–ASI10), CSA MAESTRO (seven layers), and an AIUC-1 crosswalk published by AIUC.
- **Not found:** an official REST API, SDKs in other languages, CI plugins, or native support in scanners, CNAPPs or ticketing tools. Third-party calculators exist on GitHub and are community-maintained.

## Capabilities

| Capability | Supported | Tier | Notes |
|---|---|---|---|
| Severity score for agentic AI vulnerabilities | ✅ | n/a | 0–10, published beside CVSS v4.0 |
| Leaves the CVSS v4.0 score unchanged | ✅ | n/a | CVSS floor guarantees AIVSS ≥ CVSS |
| Reproducible scoring (no weights or arithmetic) | ✅ | n/a | Categorical labels plus two lookup tables |
| Explicit handling of missing evidence | ✅ | n/a | X value, provisional report, min/max range, reassess-by date |
| Remediation timeline recommendation | ⚠️ | Level 2 | SSVC / BOD 26-04 track; the A2 overlay is labelled experimental and uncalibrated |
| Machine-readable input and output | ✅ | n/a | Three JSON Schemas |
| Worked reference examples | ✅ | n/a | Ten synthetic ASI fixtures, not real incidents |
| Domain profiles (finance, healthcare) | ⚠️ | n/a | Candidates only; calibrated by their owners |
| Predictive / non-agentic ML scoring | ❌ | n/a | Possible in a future version |
| AI safety, jailbreak, bias, model quality, privacy-compliance scoring | ❌ | n/a | Explicitly out of scope |
| Vulnerability discovery or scanning | ❌ | n/a | It scores findings; it does not find them |
| Empirically calibrated table values | ❌ | n/a | Planned expert pairwise-comparison study |

### What It Does Well

- Keeps CVSS intact, so existing dashboards, SLAs and audit evidence built on CVSS stay valid.
- Removes assessor arithmetic. Two assessors with the same evidence should reach the same Effect Class and score.
- Refuses to treat unknowns as safe. The site states that "Missing evidence is not treated as low risk."
- Names the properties that actually make agent bugs worse (language-steered tool calls, persistent context, cross-agent propagation), which improves the written justification even if the number is ignored.
- Ships schemas and a reference implementation at the same time as the spec.

### What It Does Not Do

- It is not a replacement for CVSS and is not owned or endorsed by FIRST.
- It is not a jailbreak-resistance or AI-safety benchmark, and it does not measure bias, model quality or ethics.
- It does not scan anything or generate findings.
- It does not cover predictive models or non-agentic LLM applications in v1.0.
- It does not give validated numbers. Tables 11 and 12 are described as baseline policy settings subject to calibration, and the calculator labels the Effect Class as unvalidated.
- The ES metric and U do not change the AIVSS score. U is informative only.
- A coarse outcome space: within a band, every A1 finding gets the same score and every A2 finding gets the same score. It ranks classes, not fine gradations.

## How To Use It

### Prerequisites

- A finding with one clearly described exploit path on an agentic system.
- Working knowledge of CVSS v4.0 scoring.
- Evidence for the agentic labels: transcripts or traces showing the tool call, memory behaviour, cross-agent hand-off, and the agent, model and harness versions.
- For the CLI: a Python environment. The required Python version and install steps were not verified (see Open Questions).

### Quickstart

Shortest verified path, using the hosted calculator:

1. Open https://aivss.owasp.org/calculator/ and load one of the OWASP Agentic Top 10 examples, or start from manual metrics.
2. Record the assessed system: agent, model and harness name and version, runtime and deployment configuration. Enter `unknown` where a value is not available.
3. Set the CVSS v4.0 Base and Threat metrics (Environmental optional), and supply exploitation evidence for E.
4. Set LC, CP, AP, RH and ES. For RH:P, name the reachable evaluator channel.
5. Read the Effect Class, cvss_score, U and AIVSS score, and copy the JSON output into the finding record.

It worked if the output shows an AIVSS score at or above cvss_score, an Effect Class, and no provisional flag. A provisional result means at least one metric is X and the finding needs re-assessment.

Do not paste internal hostnames, tenant identifiers or sensitive finding detail into the hosted page until its data handling is confirmed. Use the local CLI for real findings.

The CLI subcommands named in the specification are below. Flags and input file layout are not reproduced here because the calculator README could not be fetched.

```bash
# Subcommand names only — verify flags against calculator-source/README before use
aivss-calc assess          # score one exploit path
aivss-calc assess-finding  # score every path of a finding, report the maximum
aivss-calc profile         # look up an AIVSS vector
```

### Common Workflows

- **Triage an agentic finding.** Score CVSS, add the five labels, record both vectors and the Effect Class on the ticket. Outcome: a ranked severity with a stated reason.
- **Handle incomplete evidence.** Mark unknown metrics X. Outcome: a provisional report with a min/max Effect Class and AIVSS range, plus a reassess-by date. Pre-release results are held at the lifecycle gate while evidence is incomplete or a model-assigned assessment lacks human confirmation.
- **Score a multi-path finding.** Assess each path, publish the per-path results and the finding-level maximum.
- **Derive a remediation timeline (Level 2).** Feed KEV status, public exposure, Automatable and Technical Impact into the SSVC / BOD 26-04 track. Outcomes are FSU (fix on system upgrade), 60D, 14D, 3D and 3DF. If the observed minimum Effect Class is A2, the AIVSS recommendation moves up one tier (FSU→60D, 60D→14D, 14D→3D). The overlay never creates or shortens 3DF, and the unmodified BOD baseline is published alongside it.
- **Calibrate assessors.** Have a second assessor reproduce the score from the same evidence, and use the ten ASI reference examples as a shared baseline.

Reference examples from the specification (synthetic fixtures, spec Table 15):

| ID | Risk | CVSS-BT | AIVSS vector metrics | Class | U | AIVSS |
|---|---|---|---|---|---|---|
| ASI01 | Agent Goal Hijack | 9.2 | LC:D/CP:S/AP:C/RH:N/ES:M | A1 | 5 | 9.7 |
| ASI02 | Tool Misuse & Exploitation | 8.3 | LC:I/CP:N/AP:N/RH:N/ES:M | A1 | 5 | 8.7 |
| ASI03 | Identity & Privilege Abuse | 9.4 | LC:M/CP:N/AP:N/RH:N/ES:M | A0 | 1 | 9.4 |
| ASI04 | Agentic Supply Chain Vulnerabilities | 8.8 | LC:I/CP:N/AP:N/RH:N/ES:W | A1 | 6 | 8.8 |
| ASI05 | Unexpected Code Execution | 8.9 | LC:D/CP:N/AP:N/RH:P/ES:M | A1 | 5 | 8.9 |
| ASI06 | Memory & Context Poisoning | 7.8 | LC:D/CP:C/AP:N/RH:N/ES:W | A2 | 9 | 9.5 |
| ASI07 | Insecure Inter-Agent Communication | 7.1 | LC:I/CP:S/AP:L/RH:N/ES:W | A2 | 9 | 9.5 |
| ASI08 | Cascading Failures | 7.9 | LC:I/CP:S/AP:L/RH:P/ES:W | A2 | 9 | 9.5 |
| ASI09 | Human-Agent Trust Exploitation | 5.7 | LC:D/CP:N/AP:C/RH:D/ES:N | A2 | 8 | 8.9 |
| ASI10 | Rogue Agents | 9.4 | LC:D/CP:C/AP:L/RH:D/ES:W | A2 | 10 | 10.0 |

Worth noticing: ASI09 moves from Medium (5.7) to 8.9, while ASI04 and ASI05 do not move at all because the CVSS floor already exceeds the A1 cell.

### CLI / API Reference Highlights

| Command / Endpoint | Purpose | Gotcha |
|---|---|---|
| `assess` | Score one exploit path | One path only; a finding is not a path |
| `assess-finding` | Score all paths of a finding | Report carries `finding_aivss_max` |
| `profile` | Look up a vector | Lookup only, no evidence checks |
| `aivss-report-v1.0.json` | Report schema | Includes `evidence_incomplete`, `provisional_class`, `x_metrics`, `reassess_by`, `boundary_adjacent_aivss`, `u_min` / `u_max` |
| Browser calculator | Same package via Pyodide | Data handling not documented on the page |
| Legacy command / AIVSS-P | Earlier experiments | Not part of the v1.0 specification |

## Implementation Guide

### Deployment Options

| Option | Best for | Trade-offs |
|---|---|---|
| Hosted browser calculator | Learning, workshops, scoring public or synthetic examples | Data handling unverified; nothing is versioned with your findings |
| Local CLI / local server from `calculator-source` | Real findings, repeatable scoring, pinning a calculator version | Someone must own the install and upgrades |
| Schema-only integration | Storing AIVSS fields in an existing tracker or findings graph | You implement or wrap the lookup logic yourself |
| Manual scoring from the PDF tables | Low volume, no tooling approval needed | Error-prone; no evidence-ladder checks |

### Reference Architecture

For a platform or DevSecOps team that already triages findings in a tracker and a cloud security tool:

- Keep CVSS v4.0 as the system of record for severity. Store AIVSS as additional fields on the same finding, never as a replacement.
- Run `aivss-calc` locally or in a pipeline step, pinned to a version, and store the JSON report as an attachment or structured fields.
- Scope it to assets tagged as agentic (coding agents, internally built MCP servers, agent frameworks in the golden path). Do not apply it to ordinary application findings.
- If a findings graph or inventory exists, add the AIVSS vector, Effect Class and ASI mapping as properties on the finding node so they can be queried with ownership data.
- Treat the SSVC / BOD 26-04 track as advisory. BOD 26-04 binds US Federal Civilian Executive Branch agencies only.

### Configuration

There is little to configure. The decisions that matter are policy choices:

| Setting | Default | Recommended | Why |
|---|---|---|---|
| CVSS version | v4.0 required | v4.0 only | Earlier guidance told practitioners not to feed v3.1 scores in; existing v3.1 findings need rescoring |
| CVSS nomenclature | Varies | Record which of CVSS-B / -BT / -BE / -BTE was used | The spec requires the label, and comparisons across findings depend on it |
| Unknown metrics | X | Always X, never N | N asserts absence; X keeps the finding provisional |
| Conformance level | Level 1 | Start at Level 1 | Level 2 overlay is experimental and uncalibrated |
| Calculator version | 1.5.0 at review | Pin and record it per report | Table values may change in later spec versions |
| Second-assessor review | Not required | Require for A2 results | A2 drives the largest jumps |

No declarative configuration sample is included because the calculator's input file format was not verified.

### Rollout Plan

| Phase | Scope | Exit criteria | Owner |
|---|---|---|---|
| 0. Proof of concept | Re-score 5–10 existing agentic findings in the calculator | Scores reproduced by a second assessor; team agrees the ranking is more sensible than CVSS alone | Platform security |
| 1. Pilot | One finding source (for example agent red-team reports); local CLI; AIVSS fields added to the finding record | Every pilot finding carries both vectors, Effect Class and ASI mapping; no provisional results older than their reassess-by date | Platform security + AppSec |
| 2. Production | All findings on assets tagged agentic; documented in the vulnerability management standard | Assessor guidance published; decision recorded on whether A2 changes the remediation SLA | Vulnerability management owner |
| 3. Steady state | Periodic recalibration against new spec versions | Spec and calculator version reviewed each release; rescoring plan when tables change | Vulnerability management owner |

Rollback is trivial: stop populating the AIVSS fields. CVSS scores are untouched, so nothing is lost except the agentic annotations.

## Security & Compliance

- **Authentication / authorization:** Not applicable. No service or accounts.
- **Secrets handling:** Not applicable. No credentials are involved.
- **Data handling:** With the local CLI, data stays on the assessor's machine. For the hosted calculator, the page does not say whether inputs are stored or sent to a server. Share links may encode inputs in the URL; unverified.
- **Network:** None required for local use.
- **Audit & logging:** The JSON report is the audit artefact. It records system identity, evidence sources, X metrics and reassess-by dates.
- **Attestations:** Not applicable. AIVSS is itself a candidate input to AI assurance frameworks through the AIUC-1 crosswalk.
- **Supply chain:** Signing, SBOM and release provenance for `aivss-calc` were not verified.
- **Known CVEs or incidents:** None found.
- **Regulatory linkage:** The Level 2 track references CISA BOD 26-04 (issued 10 June 2026; Phase III remediation timelines effective 7 December 2026). The overlay does not alter the BOD clock, the compliance obligation or a KEV due date.

## Operations

- **Scaling limits and quotas:** None; scoring is a table lookup.
- **Monitoring:** Track the count of provisional findings and findings past their reassess-by date.
- **Failure modes:** Inconsistent label assignment between assessors (especially LC:I versus LC:M, and CP:S versus CP:C); treating X as N; scoring a whole finding as one path; reading pre-v1.0 material and applying AARS arithmetic.
- **Backup / disaster recovery:** Not applicable beyond normal retention of finding records.
- **Upgrade and version policy:** Three public versions in about 18 months, with a full model change between v0.8 and v1.0. Table changes will ship as new specification versions. Expect to rescore when that happens.
- **Support model:** Community only, through the OWASP project and its GitHub repository. No SLA.
- **Day-2 toil:** Re-assessing provisional findings, rescoring after spec updates, and keeping assessor guidance current.

## Licensing & Cost

Free. The project site states that content is Creative Commons Attribution-ShareAlike 4.0 unless otherwise specified. The licence text for the specification PDF and for the calculator source (the repo lists a LICENSE.md) was not read. CVSS is owned by FIRST.Org, and the calculator uses the CVSS v4.0 MacroVector lookup.

| Tier | Price metric | Includes | Notable limits |
|---|---|---|---|
| Specification | Free | PDF, Google Doc source of truth | Community specification, not a formal standards-body standard |
| Reference calculator | Free | CLI, local server, browser page, JSON Schemas | Community support only |

The real cost is assessor time. A rough estimate, not sourced: 15–30 minutes per finding beyond normal CVSS scoring once assessors are trained, mostly spent gathering evidence for the labels.

## Alternatives & Comparison

| | OWASP AIVSS v1.0 | CVSS v4.0 alone | CISA / CERT-CC SSVC |
|---|---|---|---|
| Deployment | Spec + Python calculator | Spec + many calculators and native tool support | Decision trees + calculators |
| Pricing model | Free | Free | Free |
| Key strength | Captures agentic properties without altering CVSS | Universal tooling and audit acceptance | Produces a decision and a timeline, not just a number |
| Key weakness | New, uncalibrated, no native tool support found | Blind to language-steered tool calls, persistence and propagation | Says nothing about agentic severity by itself |
| Lock-in risk | Low; fields are additive | None | None |

Pick CVSS alone when agentic systems are a negligible share of findings. Pick SSVC when the need is a remediation decision and deadline. Pick AIVSS when agentic findings are frequent enough that their ranking against ordinary bugs is being argued case by case; it layers on the other two and does not compete with them. The OWASP Top 10 for Agentic Applications and CSA MAESTRO are taxonomies and threat-modelling aids, not scoring systems, and AIVSS maps to both. A home-grown "agentic bump" rule is the build-it-ourselves option; it is quicker to write but harder to defend to an auditor or a vendor than a published OWASP rule.

## Evaluation

### Fit

- **Coding agents and assistants under enterprise GitHub governance.** Findings about agent mode, tool permissions and extension or MCP binding map naturally onto LC, AP and ES.
- **Internally built MCP servers and agent tooling.** ES (extension binding surface) and LC give a vocabulary for design review as well as for scoring.
- **Cloud security findings.** No evidence was found that CNAPP or scanner vendors emit AIVSS vectors, so scores would be assigned by hand or by a wrapper and stored as custom fields.
- **Vulnerability management standards.** Adding AIVSS as an optional annotation for agentic assets is low-risk because CVSS-based SLAs are unaffected. Using AIVSS to change SLAs is a policy decision that should wait for calibration.
- **Container and supply-chain controls.** Largely unaffected. ASI04 (agentic supply chain) is the overlap, and in the reference example it does not move the score.

### Risks & Limitations

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| Table values change after calibration, forcing rescoring | High | Medium | Store vectors and evidence, not just the number; pin spec and calculator version per report |
| Assessors assign labels inconsistently | Medium | Medium | Second-assessor check on A2; shared reference examples; written guidance for LC:I vs LC:M |
| Teams apply superseded v0.5 / v0.8 arithmetic from older articles | Medium | Low | Link only to the v1.0 PDF; require the `AIVSS:1.0/` vector prefix |
| Sensitive finding detail entered into the hosted calculator | Medium | Medium | Use the local CLI for real findings until data handling is confirmed |
| No native support in scanners or trackers | High | Low | Custom fields and a thin wrapper around the JSON Schemas |
| Score inflation: A2 pushes Medium findings to 8.9 | Medium | Medium | Keep CVSS as the SLA driver during the trial |
| Thin validation: the one published field test used model assessors and small lab apps | High | Medium | Treat as a ranking aid, not an objective measurement |
| Project continuity depends on a small volunteer lead group | Low | Medium | Additive fields make exit cheap |

### Open Questions

- [ ] What licence covers the v1.0 specification PDF and the `calculator-source` code? Read LICENSE.md in the repo and the PDF front matter.
- [ ] Exact install and run steps for `aivss-calc` 1.5.0, required Python version, and whether it is published to PyPI. Read `calculator-source/README` (GitHub blocked automated fetch).
- [ ] Does the hosted calculator keep or transmit inputs, and do share links encode finding data in the URL? Inspect network traffic in a browser session.
- [ ] Is there a Conformance Level 3, and what does it require? Read Section 9 of the PDF in full.
- [ ] Full SSVC / BOD 26-04 decision table as reproduced in Section 7.3. Read the PDF, and compare with CISA's own Table 1.
- [ ] Content of the AIUC-1 × AIVSS crosswalk (standard.aiuc-1.com/crosswalks/owasp-aivss).
- [ ] What Section 6.8 says about domain profiles and future scope.
- [ ] Do the cloud security, code scanning or ticketing tools already in use plan to support AIVSS fields? Ask the vendors.
- [ ] Timeline and method for the planned calibration study.
- [ ] How are multi-agent findings with several trust boundaries decomposed into paths in practice? Test on a real finding.

## Verdict

**Trial.** The v1.0 design is a clear improvement on earlier drafts: it leaves CVSS alone, replaces subjective arithmetic with a published lookup, and is honest about missing evidence. It is cheap to try and cheap to abandon. It should not drive remediation SLAs yet, because the specification is days old, its table values are declared uncalibrated, validation is thin, and no tooling ecosystem exists beyond the reference calculator.

Conditions that would move this to **adopt**: a published calibration study, a stable spec across at least one revision cycle, and AIVSS fields appearing natively in at least one scanner or tracker in use. Conditions that would move it to **hold**: another breaking model change, or FIRST publishing its own agentic guidance for CVSS that makes a parallel score redundant.

Confidence is medium. The mechanics rest on the primary specification and the project site, read on 29–30 December 2026. The calculator README, licence text and parts of Sections 6, 7 and 9 were not read directly.

## References

1. [OWASP AIVSS project site](https://aivss.owasp.org/) — primary, accessed 2026-12-30
2. [OWASP AIVSS — Agentic AI Vulnerability Scoring System v1.0 (PDF)](https://aivss.owasp.org/assets/OWASP-AIVSS-v1.0.pdf) — primary specification, accessed 2026-12-30
3. [OWASP AIVSS 1.0 Calculator](https://aivss.owasp.org/calculator/) — primary tool, accessed 2026-12-30
4. [OWASP/www-project-artificial-intelligence-vulnerability-scoring-system](https://github.com/OWASP/www-project-artificial-intelligence-vulnerability-scoring-system) — repository, accessed 2026-12-30 (README copy available to the fetcher predated v1.0)
5. [OWASP AI Vulnerability Scoring System (AIVSS) project page](https://owasp.org/projects/ai-vulnerability-scoring-system-aivss) — OWASP Foundation, accessed 2026-12-23
6. [OWASP AIVSS v1.0: Scoring Agentic AI Vulnerabilities Beside CVSS](https://blog.ogwilliam.com/post/owasp-aivss-v1-agentic-ai-vulnerability-scoring) — third-party analysis, accessed 2026-12-30
7. [OWASP AIVSS v1.0 Is Out: Why Agentic AI Needs a Score Beside CVSS](https://hackersonlineclub.com/owasp-aivss-v1-agentic-ai-scoring/) — third-party, accessed 2026-12-30
8. [OWASP Global AppSec: New AI vulnerability scoring system unveiled](https://www.scworld.com/resource/owasp-global-appsec-new-ai-vulnerability-scoring-system-unveiled) — SC Media, background on the pre-v1.0 model, accessed 2026-12-30
9. [OWASP AIVSS guide (v0.8)](https://nhimg.org/owasp-aivss-guide) — third-party, describes the superseded AARS model, accessed 2026-12-30
10. [CISA BOD 26-04: Frequently asked questions](https://www.tenable.com/blog/cisa-bod-26-04-FAQ-vulnerability-remediation-impact) — Tenable, context for the Level 2 track, accessed 2026-12-30
11. [CISA orders agencies to patch within 3 days (BOD 26-04 phases)](https://cybersecuritynews.com/cisa-patch-vulnerabilities-3-days/) — third-party, accessed 2026-12-30

## Related Notes

- [[AI Security - MOC]]
- [[FIRST - CVSS v4.0|CVSS v4.0]]
- [[CISA - SSVC|CISA SSVC]]
- [[OWASP Top 10 for Agentic Applications]]
- [[CSA MAESTRO]]
- [[AIUC-1]]
- [[GitHub Enterprise EMU Governance]]

## Changelog

| Date | Change | By |
|---|---|---|
| 2026-12-30 | Initial research note | agent |
