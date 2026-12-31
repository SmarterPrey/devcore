---
product: "CVSS v4.0 (Common Vulnerability Scoring System)"
vendor: "FIRST.Org, Inc. (CVSS Special Interest Group)"
url: "https://www.first.org/cvss/"
docs: "https://www.first.org/cvss/v4.0/specification-document"
updated: 2026-12-31
---

# FIRST — CVSS v4.0

> [!abstract] One-liner
> CVSS v4.0 is the FIRST standard for describing the technical severity of a vulnerability as a vector string and a 0.0–10.0 score, for teams that need a common severity language across scanners, advisories and vendors.

## Summary

- **What:** An open severity-scoring standard owned by FIRST. Version 4.0 was first published on 1 November 2023. The current specification document is version 1.2, dated 18 June 2024.
- **How it works:** Assign values to 11 mandatory Base metrics, then optionally refine with one Threat metric and the Environmental metrics. The vector maps to one of 270 expert-ranked sets, a lookup table gives that set's score, and interpolation adjusts it within the set. Supplemental metrics add context but never change the score.
- **Why it matters here:** It is the severity input to most finding triage, and [[OWASP - AIVSS|OWASP AIVSS]] requires a v4.0 score as its starting point. Tools still mix v3.1 and v4.0, and some drop v4.0 data silently.
- **Effort to adopt:** Low to store and display v4.0 vectors. Moderate to add Threat data automatically. High to add Environmental data, because it depends on a trustworthy asset inventory.
- **Verdict:** Adopt as the severity standard, alongside v3.1 while sources remain mixed. Do not use the Base score alone as a priority or an SLA trigger.

## What It Is

CVSS is a scoring standard, not a scanner or a database. An assessor describes a vulnerability with a fixed set of metrics, and the standard turns the resulting vector string into a number and a severity band. It is maintained by the CVSS Special Interest Group (SIG) at FIRST, a US-based non-profit.

There are no editions or tiers. The document set, with versions as read on 31 December 2026:

| Document | Version | Date | Use it for |
|---|---|---|---|
| Specification Document | 1.2 | 2024-06-18 | Metric definitions, vector format, scoring method |
| User Guide | 1.2 | 2025-11-14 | Changes from v3.1, scoring guidance, libraries, chaining |
| Consumer Implementation Guide | 1.0 | 2026-01-06 | Adding Threat and Environmental data; maturity model |
| FAQ | 1.10 | 2026-07-17 | Rationale, EPSS, SSVC, AIVSS, calculator validation |
| Examples | 1.10 | 2026-12-17 | Worked CVEs with v3.1 and v4.0 scores |

These are document revisions. The standard itself is still v4.0, and vectors still start with `CVSS:4.0`.

## Problem It Solves

Scanners, vendors and advisory databases all describe vulnerabilities differently. CVSS gives them one vocabulary, and the vector shows why a score is what it is.

Version 4.0 responds to specific weaknesses in v3.1. High Attack Complexity mixed two different things: defeating a defence such as ASLR, and waiting for a condition such as a race. The Scope metric is replaced by separate impact metrics for the vulnerable system and for systems beyond it. The User Guide also acknowledges concerns that many Base scores are too high, and answers them by giving threat intelligence more effect on the score.

The alternatives are vendor severity labels, a home-grown scale, or a decision method such as [[CISA - SSVC|CISA SSVC]] that does not depend on a severity number.

## How It Works

### Architecture

There is no service to run. CVSS is a specification, a lookup table, a reference calculator and data schemas. Work is split between two parties: the provider (vendor, CNA or advisory database) publishes Base and optionally Supplemental metrics, and the consumer adds Threat and Environmental metrics.

```mermaid
flowchart LR
  A[Provider<br/>Base metrics] --> B[CVSS-B]
  T[Threat intelligence<br/>Exploit Maturity E] --> C[Consumer enrichment]
  V[Asset inventory<br/>CR IR AR and modified Base] --> C
  B --> C
  C --> D[MacroVector<br/>one of 270 sets]
  D --> E[Lookup table<br/>plus interpolation]
  E --> F[CVSS-BT / -BE / -BTE<br/>severity]
  F --> G[Prioritization<br/>with other risk inputs]
  P[Supplemental metrics<br/>no score effect] -.-> G
```

### Core Concepts

| Group | Set by | Changes the score | Content |
|---|---|---|---|
| Base | Provider | Yes, mandatory | Intrinsic properties, constant over time and across environments |
| Threat | Consumer | Yes, only downward from the default | Exploit Maturity (E) |
| Environmental | Consumer | Yes, up or down | Security requirements and modified Base metrics |
| Supplemental | Provider | No | Extra context such as Automatable and Safety |

**Base metrics: exploitability**

| Metric | Abbreviation | Values |
|---|---|---|
| Attack Vector | AV | Network (N), Adjacent (A), Local (L), Physical (P) |
| Attack Complexity | AC | Low (L), High (H) |
| Attack Requirements | AT | None (N), Present (P) |
| Privileges Required | PR | None (N), Low (L), High (H) |
| User Interaction | UI | None (N), Passive (P), Active (A) |

AC covers what an attacker must do to defeat built-in defences. AT covers deployment or execution conditions that must hold for the attack to work, such as a race condition or an on-path position.

**Base metrics: impact**

| Metric | Vulnerable system | Subsequent system | Values |
|---|---|---|---|
| Confidentiality | VC | SC | High (H), Low (L), None (N) |
| Integrity | VI | SI | High (H), Low (L), None (N) |
| Availability | VA | SA | High (H), Low (L), None (N) |

The vulnerable system is where the flaw exists and is exploited. Subsequent systems are anything else that suffers impact, which can include human safety. In cross-site scripting, for example, the FAQ treats the web application as the vulnerable system and the user's browser as the subsequent system.

**Threat metric**

| Metric | Abbreviation | Values |
|---|---|---|
| Exploit Maturity | E | Not Defined (X), Attacked (A), Proof-of-Concept (P), Unreported (U) |

**Environmental metrics**

| Metrics | Abbreviations | Values |
|---|---|---|
| Confidentiality, Integrity and Availability Requirements | CR, IR, AR | Not Defined (X), High (H), Medium (M), Low (L) |
| Modified Base metrics | MAV, MAC, MAT, MPR, MUI, MVC, MVI, MVA, MSC, MSI, MSA | Same values as the Base metric, plus Not Defined (X) |
| Safety value | MSI and MSA only | Safety (S), above High |

**Supplemental metrics**

| Metric | Abbreviation | Values besides Not Defined (X) |
|---|---|---|
| Safety | S | Present (P), Negligible (N) |
| Automatable | AU | No (N), Yes (Y) |
| Recovery | R | Automatic (A), User (U), Irrecoverable (I) |
| Value Density | V | Diffuse (D), Concentrated (C) |
| Vulnerability Response Effort | RE | Low (L), Moderate (M), High (H) |
| Provider Urgency | U | Clear, Green, Amber, Red |

**Nomenclature.** The specification asks for a label wherever a numerical score is shown.

| Label | Metric groups explicitly used |
|---|---|
| CVSS-B | Base |
| CVSS-BT | Base and Threat |
| CVSS-BE | Base and Environmental |
| CVSS-BTE | Base, Threat and Environmental |

The labels say which metrics someone chose, not which ones were calculated. Every score uses all three groups, with defaults for anything unset.

**Severity bands**

| Band | Score |
|---|---|
| None | 0.0 |
| Low | 0.1–3.9 |
| Medium | 4.0–6.9 |
| High | 7.0–8.9 |
| Critical | 9.0–10.0 |

### Data Flow

How a vector becomes a score:

1. **Apply defaults.** An unset E counts as Attacked. Unset CR, IR and AR count as High. Unset modified metrics take the Base value. An unenriched score is therefore a worst case.
2. **Find the MacroVector.** Metrics are grouped into six equivalence sets, and the level reached in each identifies the MacroVector.
3. **Look up its score.** The highest-severity vector in each MacroVector takes the score listed in `cvss_lookup.js` in FIRST's reference calculator.
4. **Interpolate.** For each equivalence set, the method takes the score gap to the next lower MacroVector and scales it by how far the vector sits below the top of its own MacroVector. The mean of those amounts is subtracted, and the result is rounded to one decimal place. Sets with no lower MacroVector are ignored.

| Equivalence set | Metrics | Levels |
|---|---|---|
| EQ1 | AV, PR, UI | 3 |
| EQ2 | AC, AT | 2 |
| EQ3 | VC, VI, VA | 3 |
| EQ4 | SC, SI, SA (with the MSI and MSA Safety value) | 3 |
| EQ5 | E | 3 |
| EQ6 | VC, VI, VA with CR, IR, AR | 2 |

EQ3 and EQ6 are not independent, so they are evaluated together and give five possible levels.

The table came from expert judgement. The SIG grouped about 15 million possible vectors into 270 sets, had experts compare them, ranked the sets with the Elo algorithm, and fitted the ranking to the severity bands kept from v3.x. There is no weighted equation to reproduce by hand. Use a validated calculator.

Example from FIRST's Examples document (CVE-2020-3549, Cisco FMC and FTD):

```text
CVSS-B   7.7  CVSS:4.0/AV:N/AC:L/AT:P/PR:N/UI:P/VC:H/VI:H/VA:H/SC:N/SI:N/SA:N
CVSS-BT  5.2  CVSS:4.0/AV:N/AC:L/AT:P/PR:N/UI:P/VC:H/VI:H/VA:H/SC:N/SI:N/SA:N/E:U
```

The same page lists 8.1 for v3.1. AT is Present because the attacker must be on-path. Recording that no exploitation or public exploit is known (E:U) moves the finding from High to Medium.

### Integration Surface

- **Vector string:** Starts with `CVSS:4.0`, uses a fixed metric order, and must contain all 11 Base metrics. It carries no score, so store both.
- **Schemas:** FIRST publishes JSON and XSD schemas. FIRST notes that its JSON schema and the one used by the CVE Program currently differ.
- **Calculator:** A hosted calculator and an open-source reference implementation, `FIRSTdotorg/cvss-v4-calculator`.
- **CVE records:** The CVE Record Format accepts `cvssV4_0` beside v3.1, v3.0 and v2.0.
- **NVD API 2.0:** v4.0 data is returned under `cvssMetricV40`.
- **GitHub REST API:** v4.0 data is returned under `cvss_severities.cvss_v4`.

**Who publishes v4.0, as of late December 2026**

| Source | v4.0 status | Evidence |
|---|---|---|
| CVE Program / CNAs | Supported in the record format; use varies by CNA | See the NVD sample below |
| NVD | Displays v4.0 supplied by others; no NIST-authored v4.0 score in the sample | See below |
| CISA ADP (Vulnrichment) | No v4.0 score in the sample | See below |
| GitHub Advisory Database | Supports v3.1 and v4.0; an advisory uses the version its maintainer chose | GitHub docs; sample below |
| npm audit | Does not pass v4.0 through in the case tested | See below |

- **NVD sample.** Of the 8,786 CVE records NVD published from 14 to 27 December 2026, 3,956 (45%) carried a v4.0 score and 1,085 (12%) carried v4.0 with no v3.x score. The scores came from 108 sources, led by VulnCheck and VulDB. None came from NIST or CISA ADP. This is a two-week count taken from the NVD API for this note, not a published statistic.
- **Earlier baseline.** VulnCheck reported in December 2025 that 25.9% of 43,002 CVEs published in 2025 had a v4.0 score, and that 49% of the v4.0-scored CVEs were published by VulDB.
- **NVD policy.** Since 15 April 2026 NIST enriches CVEs by priority and no longer routinely adds its own severity score when the CNA supplied one.
- **NVD data quality.** NIST announced on 28 April 2026 that about 4,500 records, 19% of those with a v4.0 score, held wrong v4.0 numbers, nearly all too high. It scheduled a correction for that evening.
- **GitHub sample.** Of the 100 most recently published reviewed npm advisories on 31 December 2026, 83 had only a v3.x vector, 16 had only a v4.0 vector, one had neither, and none had both.
- **npm audit test.** GitHub scores GHSA-4fq2-59rh-c7cw at 5.7 with a v4.0 vector only. On 31 December 2026, `npm audit --json` (npm 11.21.3) reported the same advisory as `"score": 0, "vectorString": null`, with severity `moderate`. The severity label survives, but the score and vector do not.

## Capabilities

| Capability | Supported | Notes |
|---|---|---|
| Vendor-neutral technical severity score | ✅ | 0.0–10.0 with a readable vector |
| Separate impact on vulnerable and subsequent systems | ✅ | Replaces Scope |
| Threat-adjusted score | ✅ | One metric, E, set by the consumer |
| Environment-adjusted score | ✅ | Needs asset data the consumer must supply |
| Safety impact | ✅ | Supplemental, or scored through MSI:S and MSA:S |
| Extension by other schemes | ✅ | Extensions Framework; the SIG does not formally approve extensions |
| Exploitation probability | ❌ | That is EPSS |
| Remediation decision or deadline | ❌ | That is SSVC or local policy |
| Business or organizational risk | ❌ | Outside the scope of CVSS |
| Prompt injection and similar AI issues | ⚠️ | FIRST says prompt injection without a measurable impact is a poor fit; measurable C, I or A impact can be scored |

### What It Does Well

- Keeps the evidence with the number. A reviewer can challenge a single metric instead of arguing about a score.
- Separates harm to the vulnerable component from harm beyond it.
- Makes incomplete scoring visible through the -B, -BT, -BE and -BTE labels.
- Works for any vulnerability, including internal findings that never get a CVE ID.

### What It Does Not Do

- **It does not measure risk.** The User Guide says Base scores "should not be used alone to assess risk." The FAQ says the same about patch prioritization.
- It does not rank findings finely. About 15 million vectors share 101 possible scores, so very different vulnerabilities can have the same number.
- It does not say when to fix something.
- It does not make different providers agree. Two sources can publish different, equally valid scores for one CVE.

### What Changed From v3.1

| Area | v3.1 | v4.0 |
|---|---|---|
| Scope | Scope metric (S) with one set of C, I, A impacts | Removed; VC/VI/VA and SC/SI/SA instead |
| Attack Complexity | One metric for all difficulty | Split into AC and the new AT |
| User Interaction | None, Required | None, Passive, Active |
| Temporal group | Exploit Code Maturity, Remediation Level, Report Confidence | Renamed Threat; only Exploit Maturity remains |
| Supplemental group | Did not exist | Six optional metrics with no score effect |
| Score calculation | Algebraic formula | Expert-ranked lookup with interpolation |
| Labels | No equivalent nomenclature | CVSS-B, -BT, -BE, -BTE |
| Severity bands | Same ranges | Same ranges |

**v3.1 scores do not convert to v4.0.** The scoring methods differ, and a v3.1 vector does not hold the information needed to set AT, choose Passive or Active, or separate the two sets of impacts. FIRST offers a script, `cvss_reverse`, for the opposite direction only: deriving a v3.1 vector from a v4.0 one. No FIRST method for v3.1 to v4.0 was found. A finding must be reassessed, and scores from the two versions should not be compared or averaged.

## How To Use It

### Prerequisites

- A description of the vulnerability that is good enough to choose each Base metric.
- A calculator that has been checked against FIRST's data.
- For Threat metrics: at least one source of exploitation evidence, such as the CISA KEV catalog.
- For Environmental metrics: asset records covering exposure, controls and confidentiality, integrity and availability needs.

### Quickstart

1. Open the [FIRST v4.0 calculator](https://www.first.org/cvss/calculator/4.0).
2. Enter the Base metrics from the published vector. This gives CVSS-B.
3. Set E from threat intelligence. This gives CVSS-BT.
4. Set the requirements and modified metrics that are true for the affected asset. This gives CVSS-BTE.
5. Save the vector, the score, the label and the source of each value on the finding.

To check the process, enter the CVE-2020-3549 vectors above. The calculator should show 7.7 and 5.2.

### Common Workflows

- **Triage a dependency finding.** Take the advisory's vector and set E. If the application never calls the vulnerable function, the User Guide says the score for that product is 0.
- **Score an internal code-scanning finding.** Scanner rule severities are not CVSS assessments of your code. Score the ones that matter by hand.
- **Adjust for exposure.** The Implementation Guide's example is a 9.3 vulnerability that becomes 8.7 when a firewall limits it to adjacent access (MAV:A). Document the control that justifies the change.
- **Score a library.** Assume the reasonable worst case for the library itself, then reassess for each product that embeds it.
- **Resolve conflicting scores.** Compare the vectors, not the numbers. Prefer the vendor's assessment for its own platform.

## Implementation Guide

### Adoption Options

FIRST's Consumer Implementation Guide defines maturity levels, which work as adoption options:

| Level | Label | What it takes | Trade-offs |
|---|---|---|---|
| 0 | None | Nothing | No shared severity language |
| 1 | CVSS-B | Ingest published vectors | Worst-case scores; FIRST warns of suboptimal prioritization |
| 2 | CVSS-BT | Automated threat intelligence | Best return for the effort; needs regular refresh |
| 3 | CVSS-BTE | Threat data plus asset data | Closest to real exposure; only as good as the inventory |

A "+" after a level means Supplemental metrics are also used.

### Configuration

The settings are policy choices. The recommendations are this note's, except where FIRST is named.

| Decision | Recommended | Why |
|---|---|---|
| Versions stored | v3.1 and v4.0 in separate fields | Sources are mixed, and the scores are not comparable |
| Fields per score | Version, vector, score, label, source, date | A bare number cannot be audited or recalculated |
| Missing v4.0 score | Treat as unknown, never as 0 | npm audit returns 0 with a null vector for v4.0-only advisories |
| Label | Always show -B, -BT, -BE or -BTE | Required by the specification's nomenclature |
| E value | Set from evidence, refresh daily | The FAQ recommends frequent, ideally daily, updates |
| Environmental changes | Require a named control and an owner | Modified metrics can hide a real exposure |
| SLA trigger | Not CVSS-B alone | Severity is not priority |

### Rollout Plan

| Phase | Scope | Exit criteria | Owner |
|---|---|---|---|
| 0. Inventory | Record which CVSS version each code scanning, dependency and cloud security tool emits | Gaps and silent v4.0 losses are known | Platform security |
| 1. Store | Add v4.0 fields beside v3.1; keep existing SLAs | Vectors, labels and sources are kept for new findings | DevSecOps |
| 2. Add Threat | Set E automatically from KEV and other sources | New findings carry CVSS-BT; refresh is monitored | Platform security |
| 3. Add Environment | Start with exposure (MAV) and CR/IR/AR on well-inventoried assets | Changes are traceable to asset data | Vulnerability management owner |
| 4. Decide | Combine severity with exploitation, exposure and business impact | SLAs no longer depend on CVSS-B alone | Vulnerability management owner |

To roll back, keep reading the v3.1 fields. Nothing is overwritten.

### Using It With AIVSS, SSVC And EPSS

These answer different questions, and FIRST's FAQ says EPSS and SSVC complement CVSS and do not replace it.

| Scheme | Question it answers | Relation to CVSS v4.0 |
|---|---|---|
| CVSS v4.0 | How severe is this technically? | — |
| EPSS | How likely is exploitation in the next 30 days? | Separate FIRST model; its FAQ warns against multiplying it by CVSS |
| SSVC | What should we do, and how soon? | CVSS impact values and Automatable can inform its decision points |
| AIVSS | Is this agentic AI finding worse than CVSS shows? | Published beside the v4.0 score |

**AIVSS.** Version 1.0 leaves the v4.0 score unchanged and uses it as a floor: the AIVSS score is never lower. During the trial, record both and keep the CVSS label on the CVSS number. AIVSS says it conforms to the CVSS Extensions Framework, but the CVSS SIG says it does not collaborate on AIVSS. FIRST's FAQ also criticizes AIVSS for averaging CVSS with other dimensions. That answer was added in March 2026, before AIVSS 1.0 replaced its arithmetic with lookup tables, so the averaging criticism does not describe the current version. The objection to blending other concerns with security severity is still worth reading.

**SSVC.** CISA's BOD 26-04 uses SSVC-based timelines for US federal agencies, and FIRST calls it a model other organizations can adapt. See [[CISA - SSVC|CISA SSVC]].

## Security & Compliance

- **Data handling:** The published vector of a public CVE is not sensitive. An Environmental vector describes your controls and exposure, so treat it as internal data. Whether the hosted calculator sends inputs to a server was not checked.
- **Audit:** The vector is the audit record. Keep the reason for every modified metric, because an auditor will ask why a score was lowered.
- **Compliance:** Some policies and contracts name a CVSS version or threshold. Check them before changing the version behind an SLA.

## Operations

- **Refresh:** Exploit Maturity changes over time. Recalculate when threat data changes, not only when a finding is created.
- **Monitoring:** Track the share of findings with a v4.0 vector, with only CVSS-B, and with a score of 0 but no vector.
- **Failure modes:** Mixing versions in one chart; dropping the label; reading a missing score as 0; leaving E stale; and trusting a stored number that does not match its vector.
- **Validation:** Recalculate scores from vectors on ingest. The NVD error in April 2026 is the reason. FIRST publishes reference sets for testing calculators, including one of about 50,000 records.
- **Versions:** Document revisions so far have been clarifications and corrections. Subscribe to changes in the specification and the lookup table.
- **Support:** Community, through the CVSS SIG. No SLA.

## Licensing & Cost

CVSS is free to use, and FIRST membership is not required. FIRST owns it and asks for attribution where applicable. Anyone publishing CVSS data must follow the specification's guidelines, which include publishing both the score and the vector. The reference calculator is licensed under BSD 2-Clause.

The real cost is collecting threat data, maintaining the asset inventory and training assessors.

## Alternatives & Comparison

| | CVSS v4.0 | CVSS v3.1 | EPSS | SSVC |
|---|---|---|---|---|
| Output | Severity, 0.0–10.0 | Severity, 0.0–10.0 | Probability, 0–1 | A decision |
| Key strength | Clearer metrics; explicit labels | Still the most common vector in the samples above | Data-driven, updated daily | Leads directly to action |
| Key weakness | Uneven publisher and tool support | Scope and AC are ambiguous | Says nothing about impact | Needs local decisions and context |
| Use it for | Severity of new findings | Sources that have not moved | Likelihood input | Remediation timing |

They work best together: CVSS for severity, EPSS and KEV for exploitation, and SSVC for the decision.

## Evaluation

### Fit

- **Dependency findings.** Good fit, but check each tool for v4.0 loss. npm audit is a confirmed example.
- **Code scanning findings.** Partial fit. Most have no CVE and no published vector, so scoring takes manual work.
- **Cloud security findings.** Good fit for CVE-based findings. Misconfigurations often have no CVSS score. Exposure data from these tools is useful for Environmental metrics.
- **Agentic AI findings.** Needed as the base for AIVSS, but CVSS alone misses some of what makes them serious.

### Risks & Limitations

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| CVSS-B used as the priority | High | High | Show the label; require threat and exposure inputs for SLAs |
| v4.0-only advisories appear as score 0 | High | High | Treat 0 with no vector as unknown; look up the advisory by GHSA ID |
| v3.1 and v4.0 scores compared directly | High | Medium | Separate fields and charts |
| Environmental metrics used to lower scores without evidence | Medium | High | Named control, owner and review date |
| Published number does not match its vector | Low | Medium | Recalculate on ingest |
| Few NIST scores to fall back on | High | Medium | Use CNA vectors and record the source |

### Open Questions

- [ ] Which CVSS versions do the code scanning, dependency and cloud security tools in use emit and store? Test each with a v4.0-only advisory.
- [ ] Does npm plan to return v4.0 vectors? No npm documentation or roadmap on this was found; the finding above rests on one direct test.
- [ ] Does NIST ever assign its own v4.0 scores? None appeared in the two-week sample, but NVD's own CVSS pages could not be read.
- [ ] Did NVD's April 2026 correction fix every affected record? The announcement was read, not a completion notice.
- [ ] When will FIRST and the CVE Program reconcile their v4.0 JSON schemas?
- [ ] Will FIRST update its AIVSS answer for AIVSS 1.0?
- [ ] Do any internal policies or contracts require v3.1 by name?

## Verdict

**Adopt**, as the severity standard for new findings, with v3.1 kept beside it for as long as sources are mixed. Version 4.0 describes vulnerabilities more precisely than v3.1, the specification has been stable since June 2024, and AIVSS depends on it. The weak point is the ecosystem: many records still have no v4.0 score, and at least one common tool discards it.

Adopting v4.0 does not fix prioritization by itself. The gain comes from adding Threat data, then exposure data, and from no longer treating CVSS-B as a priority.

Confidence is high on the metrics, scoring method and changes from v3.1, which come from FIRST's own documents. It is medium on adoption, which rests on short samples and one npm test from December 2026.

## References

1. [CVSS v4.0 Specification Document, v1.2](https://www.first.org/cvss/v4.0/specification-document) — primary, accessed 2026-12-31
2. [CVSS v4.0 User Guide, v1.2](https://www.first.org/cvss/v4.0/user-guide) — primary, accessed 2026-12-31
3. [CVSS v4.0 FAQ, v1.10](https://www.first.org/cvss/v4.0/faq) — primary, accessed 2026-12-31
4. [CVSS v4.0 Examples, v1.10](https://www.first.org/cvss/v4.0/examples) — primary, source of the CVE-2020-3549 vectors and scores, accessed 2026-12-31
5. [CVSS v4.0 Consumer Implementation Guide, v1.0](https://www.first.org/cvss/v4.0/implementation-guide) — primary, accessed 2026-12-31
6. [CVSS data representations](https://www.first.org/cvss/data-representations) — primary, JSON and XSD schemas, accessed 2026-12-31
7. [FIRSTdotorg/cvss-v4-calculator](https://github.com/FIRSTdotorg/cvss-v4-calculator) — primary, repository licence checked through the GitHub API, accessed 2026-12-31
8. [EPSS FAQ](https://www.first.org/epss/faq) — primary, accessed 2026-12-31
9. [NVD news and announcements](https://www.nist.gov/itl/nvd) — primary, April 2026 enrichment policy and v4.0 score correction, accessed 2026-12-31
10. [NVD CVE API 2.0](https://services.nvd.nist.gov/rest/json/cves/2.0?pubStartDate=2026-12-14T00:00:00.000&pubEndDate=2026-12-28T00:00:00.000) — primary data for the two-week sample, accessed 2026-12-31
11. [CVE Record Format schema](https://raw.githubusercontent.com/CVEProject/cve-schema/main/schema/CVE_Record_Format.json) — primary, accessed 2026-12-31
12. [About the GitHub Advisory Database](https://docs.github.com/en/code-security/concepts/vulnerability-reporting-and-management/github-advisory-database) — primary, accessed 2026-12-31
13. [GitHub security advisories support CVSS 4.0](https://github.blog/changelog/2024-09-13-github-security-advisories-support-cvss-4-0) — primary, accessed 2026-12-31
14. [GitHub global advisories API](https://api.github.com/advisories?ecosystem=npm&type=reviewed&per_page=100&sort=published) — primary data for the npm advisory sample, accessed 2026-12-31
15. [GHSA-4fq2-59rh-c7cw](https://github.com/advisories/GHSA-4fq2-59rh-c7cw) — advisory used in the npm audit test, read through the GitHub API, accessed 2026-12-31
16. [Critical CVEs, CVSS v4, and the Adoption Gap No One Talks About](https://www.vulncheck.com/blog/cvss-severity) — VulnCheck, third-party analysis dated 2025-12-15, accessed 2026-12-31
17. [OWASP AIVSS project site](https://aivss.owasp.org/) — primary for AIVSS, accessed 2026-12-31
18. [CISA BOD 26-04](https://www.cisa.gov/news-events/directives/bod-26-04-prioritizing-security-updates-based-risk) — primary, accessed 2026-12-31
19. [CVSS v3.1 Specification Document](https://www.first.org/cvss/v3.1/specification-document) — primary, for the v3.1 comparison, accessed 2026-12-31

## Related Notes

- [[OWASP - AIVSS|OWASP AIVSS]]
- [[CISA - SSVC|CISA SSVC]]
