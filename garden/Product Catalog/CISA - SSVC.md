---
product: "SSVC (Stakeholder-Specific Vulnerability Categorization)"
vendor: "CERT/CC at Carnegie Mellon University's Software Engineering Institute (method and tooling); CISA (customized decision tree, guide and published data)"
url: "https://www.cisa.gov/stakeholder-specific-vulnerability-categorization-ssvc"
docs: "https://www.cisa.gov/sites/default/files/publications/cisa-ssvc-guide%20508c.pdf"
updated: 2026-12-31
---

# CISA — SSVC

> [!abstract] One-liner
> SSVC is a decision method that turns a few categorical facts about a vulnerability and its context into an action priority, such as CISA's Track, Track*, Attend or Act, for teams that need to decide what to fix first and not only how severe it is.

## Summary

- **What:** A set of decision tables for prioritizing vulnerability response, created by Carnegie Mellon's Software Engineering Institute (SEI) with CISA. CISA publishes its own version. It is a method with free supporting tools, not a product.
- **How it works:** Answer a handful of questions with fixed values (is it exploited, can exploitation be automated, how much control does it give, how much does the mission depend on it), then read the outcome from a table. There is no score and no arithmetic.
- **Why it matters here:** Findings from code scanning, dependency and cloud security tools arrive with severities that do not say what to do. SSVC supplies the action, and CISA already publishes three of the inputs in CVE records. It is also the basis of AIVSS's optional Level 2 track.
- **BOD 26-04:** Since June 2026 a CISA directive uses an SSVC-style table to set remediation deadlines, from 3 days to the next system upgrade. It binds US federal civilian agencies only. Others can borrow the table as a reference.
- **Effort to adopt:** Low for CVE findings using the BOD 26-04 table, since only asset exposure is local. Moderate for the full CISA tree, which needs agreed answers about mission and public well-being impact.
- **Verdict:** Adopt for findings that have a CVE ID; trial for the rest.

## What It Is

SSVC is a system for prioritizing actions during vulnerability management. Its central idea is that a supplier writing a patch, a deployer applying it and a coordinator publicizing it make different decisions, so each gets its own decision table. The output is a decision, in words, not a number.

SEI created SSVC in 2019 in collaboration with CISA. In 2020 CISA worked with SEI on a customized tree for vulnerabilities relevant to the US government, state, local, tribal and territorial governments, and critical infrastructure. SEI published SSVC version 2.0 on 30 April 2021, which added the coordinator role. CISA published its guide in November 2022.

There are therefore several SSVC tables, and it matters which one is meant:

| Table | Published by | Stakeholder and decision | Decision points | Outcomes |
|---|---|---|---|---|
| Supplier Patch Development Priority 1.0.0 | CERT/CC | Supplier: how urgently to create a patch | Exploitation, Utility, Technical Impact, Public Safety Impact | Defer, Scheduled, Out-of-Cycle, Immediate |
| Deployer Patch Application Priority 1.0.0 | CERT/CC | Deployer: how urgently to apply a patch | Exploitation, System Exposure, Automatable, Human Impact | Defer, Scheduled, Out-of-Cycle, Immediate |
| Coordinator Triage 1.0.0 | CERT/CC | Coordinator: whether to take on a report | Report Public, Supplier Contacted, Report Credibility, Supplier Cardinality, Supplier Engagement, Utility, Public Safety Impact | Decline, Track, Coordinate |
| Coordinator Publish 1.0.0 | CERT/CC | Coordinator: whether to publish | Supplier Involvement, Exploitation, Public Value Added | Publish, Do Not Publish |
| CISA Coordinator 2.0.3 | CISA | CISA's own prioritization and messaging | Exploitation, Automatable, Technical Impact, Mission and Well-Being Impact | Track, Track*, Attend, Act |
| CISA BOD 26-04 1.0.0 | CISA; encoded by CERT/CC | Federal agency: remediation deadline | In KEV, Publicly Exposed, Automatable, Technical Impact | Fix on system upgrade, 60 days, 14 days, 3 days, 3 days and forensic triage |

The CISA tree differs from the CERT/CC deployer table in three practical ways. It has no input for whether your copy of the system is exposed. It asks about impact on mission functions across government and critical infrastructure, not only your own organization. Its outcomes describe who should pay attention and roughly how fast, where the deployer outcomes describe how a patching team should schedule the work.

**Versions as of late December 2026:**

| Item | Version | Date |
|---|---|---|
| SSVC report (SEI) | 2.0 | 30 April 2021 |
| CISA SSVC Guide | November 2022 edition | November 2022 |
| CISA Coordinator table, used in CVE records | 2.0.3 | Still used in records checked on 31 December 2026 |
| CERT/CC repository and `certcc-ssvc` package | 2026.10.0 | 23 October 2026 |
| BOD 26-04 | Original | 10 June 2026 |
| BOD 26-04 Implementation Guidance | Updated | 10 December 2026 |

## Problem It Solves

Severity scores rank vulnerabilities but do not say what to do. A backlog sorted by CVSS puts an unexploited critical on an isolated host above an actively exploited medium on an internet-facing one, and the team still has to decide which deserves an out-of-hours change. CISA makes the same point in its BOD 26-04 guidance: labels such as "critical" or "high" do not prescribe specific actions.

The people who feel this are platform and DevSecOps teams facing more findings than they can fix, system owners asked to interrupt planned work, and whoever has to explain later why something waited. The usual alternatives are severity-based deadlines, a vendor's proprietary risk score, or case-by-case argument. SSVC replaces them with a small table that anyone can read, challenge and reproduce.

## How It Works

### Architecture

There is no service to run. SSVC is a set of decision points, a table that maps each combination of values to an outcome, and JSON formats for exchanging both. Some inputs describe the vulnerability and can come from public data. Others describe your environment and cannot.

```mermaid
flowchart LR
  A[Finding with a CVE ID] --> B[CVE record<br/>CISA ADP container]
  B --> C[Exploitation<br/>Automatable<br/>Technical Impact]
  A --> K[KEV catalog]
  D[Asset inventory] --> E[Publicly Exposed]
  F[Service owners] --> G[Mission Prevalence<br/>Public Well-Being Impact]
  C --> H[CISA tree]
  G --> H
  H --> I[Track / Track* /<br/>Attend / Act]
  C -->|Automatable,<br/>Technical Impact| J[BOD 26-04 table]
  K --> J
  E --> J
  J --> L[Remediation<br/>timeline]
```

### Core Concepts

| Term | Means | Notes |
|---|---|---|
| Decision point | One question with a fixed, ordered set of values | Versioned separately, for example `ssvc:A:2.0.0` for Automatable |
| Decision table or tree | Maps every combination of values to one outcome | The same content in two shapes |
| Outcome | The resulting priority | A category, not a score |
| Stakeholder role | Supplier, deployer or coordinator | One organization can hold several |
| Mission essential function (MEF) | A function directly tied to the organization's mission | Basis for Mission Prevalence |
| No "unknown" value | CISA picks the most reasonable assumption from prior events | CERT/CC suggests listing every value still possible when sharing partial information |

**CISA decision points and values.** Definitions are condensed from the CISA guide:

| Decision point | Value | Meaning |
|---|---|---|
| (State of) Exploitation | None | No evidence of active exploitation and no public proof of concept |
| | Public PoC | A typical public proof of concept exists, or the exploitation method is well known |
| | Active | Shared, observable, reliable evidence of use in the wild, from a credible public source |
| Technical Impact | Partial | Limited control or information exposure, or a low chance of total control. Denial of service counts as partial |
| | Total | Total control of the software's behavior, or total disclosure of information on the system. Leaked credentials that give total control also count |
| Automatable | No | Reconnaissance, weaponization, delivery and exploitation cannot all be reliably automated |
| | Yes | All four steps can be reliably automated |
| Mission Prevalence | Minimal | Neither of the values below applies |
| | Support | The component only supports MEFs, for two or more entities |
| | Essential | The component directly provides at least one MEF for at least one entity |
| Public Well-Being Impact | Minimal | Below the threshold for Material in every aspect |
| | Material | Any of: physical distress or injury, major harm to other parties or the environment, likely bankruptcy of multiple people, widespread psychological harm |
| | Irreversible | Any of: multiple fatalities likely, likely loss of the cyber-physical system, extreme external harm, destabilized social systems |

Exploitation describes the present. It does not predict future exploitation, so it should be timestamped. The guide also defines Mitigation Status, which should be tracked but does not change the decision.

**Combining the last two points into Mission and Well-Being** (guide Table 8):

| Mission Prevalence | Well-being: Minimal | Well-being: Material | Well-being: Irreversible |
|---|---|---|---|
| Minimal | Low | Medium | High |
| Support | Medium | Medium | High |
| Essential | High | High | High |

**The four CISA outcomes** (guide Table 1, condensed):

| Outcome | What CISA says it means | Remediation |
|---|---|---|
| Track | No action required at this time. Keep tracking, and reassess if new information appears | Within standard update timelines |
| Track* | Has specific characteristics that may need closer monitoring for changes | Within standard update timelines |
| Attend | Needs attention from supervisory-level staff. May involve seeking assistance or information and publishing a notification | Sooner than standard update timelines |
| Act | Needs attention from supervisory-level and leadership-level staff. Groups typically meet to agree a response, then carry it out | As soon as possible |

The guide gives no number of days for any outcome.

**Full CISA decision table** (guide Table 9, all 36 rows):

| Row | Exploitation | Automatable | Technical Impact | Mission and Well-Being | Decision |
|---|---|---|---|---|---|
| 1 | none | no | partial | low | Track |
| 2 | none | no | partial | medium | Track |
| 3 | none | no | partial | high | Track |
| 4 | none | no | total | low | Track |
| 5 | none | no | total | medium | Track |
| 6 | none | no | total | high | Track\* |
| 7 | none | yes | partial | low | Track |
| 8 | none | yes | partial | medium | Track |
| 9 | none | yes | partial | high | Attend |
| 10 | none | yes | total | low | Track |
| 11 | none | yes | total | medium | Track |
| 12 | none | yes | total | high | Attend |
| 13 | poc | no | partial | low | Track |
| 14 | poc | no | partial | medium | Track |
| 15 | poc | no | partial | high | Track\* |
| 16 | poc | no | total | low | Track |
| 17 | poc | no | total | medium | Track\* |
| 18 | poc | no | total | high | Attend |
| 19 | poc | yes | partial | low | Track |
| 20 | poc | yes | partial | medium | Track |
| 21 | poc | yes | partial | high | Attend |
| 22 | poc | yes | total | low | Track |
| 23 | poc | yes | total | medium | Track\* |
| 24 | poc | yes | total | high | Attend |
| 25 | active | no | partial | low | Track |
| 26 | active | no | partial | medium | Track |
| 27 | active | no | partial | high | Attend |
| 28 | active | no | total | low | Track |
| 29 | active | no | total | medium | Attend |
| 30 | active | no | total | high | Act |
| 31 | active | yes | partial | low | Attend |
| 32 | active | yes | partial | medium | Attend |
| 33 | active | yes | partial | high | Act |
| 34 | active | yes | total | low | Attend |
| 35 | active | yes | total | medium | Act |
| 36 | active | yes | total | high | Act |

Three patterns stand out. Low mission and well-being impact never rises above Track unless the vulnerability is both actively exploited and automatable. Act needs active exploitation in every case. Without active exploitation, Attend needs High mission and well-being impact.

### Data Flow

1. **Identify.** Take one vulnerability on one asset or service, and find its CVE ID if it has one.
2. **Fetch the published values.** Read Exploitation, Automatable and Technical Impact from the CISA container in the CVE record.
3. **Add local context.** For the CISA tree, that is Mission Prevalence and Public Well-Being Impact. For the BOD 26-04 table, it is whether the asset is publicly exposed.
4. **Look up the outcome** in the chosen table.
5. **Record it** with the input values, table version and timestamp.
6. **Re-evaluate** when an input changes, most often because exploitation starts or exposure changes.

### Integration Surface

- **CVE records and Vulnrichment.** CISA publishes three SSVC values per analyzed CVE in its Authorized Data Publisher (ADP) container. They are available through the CVE Services API and the `cisagov/vulnrichment` repository. First-party and CC0-licensed.
- **CISA SSVC Calculator:** https://www.cisa.gov/ssvc-calculator. Walks through the CISA tree and exports PDF or JSON.
- **CERT/CC calculator (Dryad):** https://certcc.github.io/SSVC/ssvc-calc/. Offers all the published tables, including BOD 26-04, and accepts custom trees.
- **Python package:** `certcc-ssvc` on PyPI, version 2026.10.0, needs Python 3.12 or later. Contains the decision points, tables and schemas. Its packaging metadata marks it as beta.
- **Data files:** each table as CSV and JSON in `CERTCC/SSVC` under `data/`.
- **JSON Schemas:** version 2.0.0 schemas for decision points, tables and selections under `data/schema/v2/`.

**What Vulnrichment does and does not publish:**

| Decision point | In the CVE record? | Where it comes from otherwise |
|---|---|---|
| Exploitation | Yes | |
| Automatable | Yes | |
| Technical Impact | Yes | |
| Mission Prevalence | No | Your own assessment |
| Public Well-Being Impact | No | Your own assessment |
| Final decision (Track to Act) | No | Compute it once the two above are known |
| KEV status | Yes, as a separate block for listed CVEs | KEV catalog |
| Publicly Exposed | No | Your asset inventory or scanner |

The SSVC block for CVE-2024-3400, as returned by the CVE Services API:

```json
{
  "type": "ssvc",
  "content": {
    "id": "CVE-2024-3400",
    "role": "CISA Coordinator",
    "options": [
      { "Exploitation": "active" },
      { "Automatable": "yes" },
      { "Technical Impact": "total" }
    ],
    "version": "2.0.3",
    "timestamp": "2024-04-17T04:00:13.543064Z"
  }
}
```

**Two JSON shapes are in use.** Vulnrichment still emits the older form above, where version 2.0.3 means SSVC 2.0 with CISA Coordinator tree version 3. The current CERT/CC format is a selection list that names each decision point by namespace, key and version, for example `"namespace": "ssvc", "key": "E", "version": "1.1.0"`. A parser should check which one it has.

**Vector string.** The CERT/CC calculator also builds a compact string that starts with `SSVCv2/`, followed by key and value pairs and a timestamp. A comment in its source gives `SSVCv2/Ps:Nm/T:T/U:E/1605040000/`. No specification for it was found, so prefer the JSON for storage and exchange.

## Capabilities

| Capability | Supported | Tier | Notes |
|---|---|---|---|
| Action priority for a vulnerability | ✅ | n/a | Four outcomes in the CISA tree |
| Role-specific decisions | ✅ | n/a | Supplier, deployer and coordinator tables |
| Published inputs for CVEs | ⚠️ | n/a | Three of the CISA tree's five inputs, and not for every older CVE |
| Fixed remediation deadlines | ⚠️ | n/a | Only in the BOD 26-04 table |
| Custom tables | ✅ | n/a | Encouraged; CERT/CC advises keeping decision point definitions unchanged |
| Machine-readable formats | ✅ | n/a | CSV, JSON and JSON Schema |
| Numeric severity score | ❌ | n/a | Deliberately left out |
| Prediction of future exploitation | ❌ | n/a | Exploitation records the present state |
| Agentic AI behavior | ❌ | n/a | No decision point covers it |
| Vulnerability discovery | ❌ | n/a | It prioritizes findings; it does not find them |

### What It Does Well

- Produces an action, which ends the "it's a 7.5, so what?" conversation.
- Keeps the reasoning visible. Anyone can trace an outcome to its row and dispute one input.
- Uses few inputs. The CISA tree has 36 rows and the BOD 26-04 table has 16.
- Puts risk appetite where it can be reviewed: in the outcome column of a file.
- Draws on free, public data for the vulnerability-side inputs.

### What It Does Not Do

- It gives a priority, not a severity. Two Act findings are not ranked against each other.
- It does not know your mission. Without local answers on mission and well-being, the CISA tree cannot be completed.
- The CISA tree does not ask whether your asset is exposed. The deployer and BOD 26-04 tables do.
- It says nothing about agentic behavior by itself. Language-steered tool calls, persistent memory and spread between agents have no decision point.
- It does not prescribe the response. CERT/CC places the response itself outside SSVC's scope.
- It does not cover findings without a CVE ID out of the box. The method still applies, but you supply every value.

## How To Use It

### Prerequisites

- An asset inventory that can say whether an asset is publicly exposed.
- For the CISA tree, a short list of services with an agreed Mission Prevalence and Public Well-Being Impact.
- A field on the finding record for each input, the outcome, the table version and the timestamp.
- For the command-line example, `curl` and `jq`. For the Python package, Python 3.12 or later.

### Quickstart

1. Fetch CISA's published values for a CVE:

   ```bash
   curl -s "https://cveawg.mitre.org/api/cve/CVE-2024-3400" \
     | jq -c '.containers.adp[]
         | select(.providerMetadata.shortName=="CISA-ADP")
         | .metrics[].other
         | select(.type=="ssvc")
         | .content.options'
   ```

   Expected output:

   ```json
   [{"Exploitation":"active"},{"Automatable":"yes"},{"Technical Impact":"total"}]
   ```

2. Decide Mission Prevalence and Public Well-Being Impact for the affected service, and combine them with the small table above.
3. Read the outcome from the full table. With active, yes and total, Low gives Attend (row 34), and Medium or High gives Act (rows 35 and 36).

An empty result means CISA has published no SSVC values for that CVE.

The same lookup with the Python package, run against version 2026.10.0:

```python
from ssvc.decision_tables.cisa.cisa_coordinate_dt import LATEST as DT

inputs = {
    "ssvc:E:1.1.0": "A",    # Exploitation: Active
    "ssvc:A:2.0.0": "Y",    # Automatable: Yes
    "ssvc:TI:1.0.0": "T",   # Technical Impact: Total
    "ssvc:MWI:1.0.0": "M",  # Mission and Well-Being: Medium
}
print([row[DT.outcome] for row in DT.mapping
       if all(row[k] == v for k, v in inputs.items())])
# ['AC']  -> Act
```

### Common Workflows

- **Triage a dependency finding.** Look up the CVE, add asset exposure, read the BOD 26-04 row. Outcome: a target date with a stated reason.
- **Triage a code scanning finding.** There is normally no CVE, so assess Technical Impact and Automatable yourself. Exploitation is usually None unless the weakness is well known or already being abused. Label the values as your own.
- **Triage a cloud misconfiguration.** Treat it as an analogy. Exposure and mission impact carry over well; Exploitation and Automatable need judgement.
- **React to a KEV addition.** Re-run every open finding for that CVE. KEV status is an input to the BOD 26-04 table and evidence of active exploitation in the CISA tree.
- **Lower a priority by mitigating.** Taking an asset off the internet changes Publicly Exposed to No and lengthens the BOD 26-04 timeline. Record the mitigation, because the change reverses if it is removed.

## Implementation Guide

Adopting SSVC means agreeing on a decision and its inputs, not installing something.

### Deployment Options

| Option | Best for | Trade-offs |
|---|---|---|
| BOD 26-04 table as a reference policy | A team that wants dates and has exposure data | Only one local input. Built for federal risk tolerance, and it ignores mission impact |
| CISA tree | Services where mission or public harm separates the urgent from the routine | Needs two local judgements; gives no dates |
| CERT/CC deployer table | A team that patches its own estate and wants exposure and impact together | Closest match to the role; 72 rows, and Human Impact needs safety and mission input |
| Custom table | Needs that none of the above meet | You own the policy and must justify it |

### Reference Architecture

For a team that already collects findings from code scanning, dependency and cloud security tools:

- Keep CVSS as the severity field. Add SSVC inputs and outcome as separate fields on the same finding.
- Enrich CVE findings automatically from the CVE record and the KEV catalog.
- Take Publicly Exposed from the cloud security tool or asset inventory, not from the person triaging.
- Store Mission Prevalence and Public Well-Being Impact on the service, not on each finding, so they are decided once.
- Compute the outcome in code from a versioned table file, and review changes to that file as policy changes.
- For agentic systems, add the AIVSS fields beside these. See [[OWASP - AIVSS|OWASP AIVSS]].

### Configuration

The decisions that matter are policy choices:

| Setting | Default | Recommended | Why |
|---|---|---|---|
| Which table | None | Start with BOD 26-04 | Three of its four inputs are public data |
| Missing Automatable and Technical Impact | CISA assumes No and Total when the CVE is not in KEV | Same, and flag it as assumed | Gives 14 days if exposed, otherwise fix on system upgrade |
| Days for Track, Attend and Act | Not defined by CISA | Set your own and write them down | The guide only says standard, sooner, or as soon as possible |
| Findings with no CVE | Outside the BOD table | Use as an analogy, labelled as such | The BOD table identifies vulnerabilities by CVE ID |
| Decision point definitions | As published | Do not change | Shared definitions let teams compare results |
| Exploitation refresh | CERT/CC suggests daily | Daily, automated | It is the input most likely to change |

### Rollout Plan

| Phase | Scope | Exit criteria | Owner |
|---|---|---|---|
| 0. Proof of concept | Re-triage 20 to 30 closed CVE findings with the BOD 26-04 table | Team agrees the order beats CVSS alone; disagreements traced to an input or a row | Platform security |
| 1. Pilot | One dependency-scanning source, enriched automatically | Every finding shows inputs, outcome and timestamp; missing data is flagged | Platform security |
| 2. Production | All CVE findings; service-level mission values agreed | Table approved by the risk owner and written into the vulnerability standard | Vulnerability management owner |
| 3. Steady state | Extend to findings without a CVE; yearly review of the table | Overrides reviewed; table version recorded on each finding | Vulnerability management owner |

The phase sizes are suggestions, not taken from a source. CERT/CC does advise that risk owners take part in building the table and that adoption is not left to the security team alone.

## Security & Compliance

- **Data handling:** Fetching a CVE record reveals only the CVE ID. Whether the hosted calculators transmit what is typed into them was not checked, so do not enter internal system names.
- **Audit:** A stored set of inputs, table version, outcome and timestamp is a complete record of why a decision was made. CERT/CC recommends keeping a change log of values.

**BOD 26-04, Prioritizing Security Updates Based on Risk**

CISA issued this directive on 10 June 2026. It revokes BOD 19-02 and BOD 22-01.

- **Who is bound:** Federal Civilian Executive Branch agencies, for federal information systems, including those another entity runs on their behalf. It excludes national security systems and certain Department of War and Intelligence Community systems. It does not apply to contractors unless their contract says so. CISA states that other organizations are not bound, and encourages them to prioritize KEV vulnerabilities.
- **Immediately:** Review and update vulnerability management policy, monitor and act on KEV updates, automate KEV reporting, and continue Cyber Hygiene scanning.
- **Within 60 days:** Update processes to handle vulnerabilities from the CVE database as well as KEV.
- **Within 180 days:** Remediate within the Table 1 timelines, and continuously identify and tag assets reachable from outside. That falls on 7 December 2026.
- **The clock:** Calendar days. It starts at the earlier of the KEV listing or the agency identifying the vulnerability on an asset and updating the federal monitoring dashboard. The timeline moves as facts change.
- **Remediation:** Eliminating the vulnerability by patching, decommissioning or other action. "Fix on system upgrade" means the next scheduled major upgrade or rebuild.
- **Forensic triage:** Rows marked this way also require checking whether the asset was compromised.

**Table 1: Remediation Timelines** (all 16 rows):

| Row | Publicly exposed | In KEV | Automatable | Technical Impact | Timeline |
|---|---|---|---|---|---|
| 1 | Yes | Yes | Yes | Total control | 3 days & forensic triage |
| 2 | Yes | Yes | Yes | Partial control | 3 days |
| 3 | Yes | Yes | No | Total control | 3 days & forensic triage |
| 4 | Yes | Yes | No | Partial control | 14 days |
| 5 | Yes | No | Yes | Total control | 3 days |
| 6 | Yes | No | Yes | Partial control | 14 days |
| 7 | Yes | No | No | Total control | 14 days |
| 8 | Yes | No | No | Partial control | 60 days |
| 9 | No | Yes | Yes | Total control | 3 days & forensic triage |
| 10 | No | Yes | Yes | Partial control | 14 days |
| 11 | No | Yes | No | Total control | 14 days |
| 12 | No | Yes | No | Partial control | 14 days |
| 13 | No | No | Yes | Total control | 60 days |
| 14 | No | No | Yes | Partial control | 60 days |
| 15 | No | No | No | Total control | Fix on system upgrade |
| 16 | No | No | No | Partial control | Fix on system upgrade |

CISA says the table is informed by SSVC. It reuses SSVC's Automatable and Technical Impact, replaces the three-value Exploitation with a yes or no on KEV, and adds exposure. It drops mission and well-being impact, and it does not output Track, Attend or Act. A vulnerability with a public proof of concept that is not in KEV is therefore treated like one with none.

## Operations

- **Re-evaluation:** CERT/CC suggests polling Exploitation daily, Utility every six months and Public Safety Impact yearly. Technical Impact should not change. Re-check exposure and mission impact when the system changes, or at the annual asset review.
- **Monitoring:** Count findings with assumed inputs, findings past their date, and manual overrides. Many overrides suggest that the table or an input is wrong.
- **Failure modes:** Marking everything Essential, which makes every Mission and Well-Being value High; treating missing data as safe; reading Exploitation None as "will not be exploited"; confusing CISA's Track with the Track outcome in CERT/CC's coordinator table; and using the KEV due date in place of an asset-specific BOD 26-04 timeline.
- **Upgrade and version policy:** Decision points and tables carry their own version numbers. The CERT/CC repository had four releases between June and October 2026. CISA says it will reassess the BOD 26-04 timelines once per fiscal year but does not want frequent changes.
- **Support model:** GitHub issues for general SSVC questions, and a CISA mailbox for the CISA version. No service commitment was found.
- **Day-2 toil:** Keeping exposure data accurate and refreshing service-level mission values.

## Licensing & Cost

Free to use, with one point to check. The CERT/CC repository puts its documentation under Creative Commons Attribution-NonCommercial 4.0, and its software and data files (including `.py`, `.json` and `.csv`) under an MIT-style SEI license. Vulnrichment data is CC0 1.0. No license statement was seen in the CISA guide.

The real cost is agreeing on mission impact and keeping asset exposure accurate.

## Alternatives & Comparison

These answer different questions, and most teams will use several together.

| | SSVC | CVSS v4.0 | EPSS | KEV | AIVSS v1.0 |
|---|---|---|---|---|---|
| Question answered | What should we do, and how soon? | How severe is it? | How likely is exploitation in the next 30 days? | Has it been exploited? | How severe is it, given agentic behavior? |
| Output | A decision category | A 0–10 score and vector | A 0–1 probability and percentile | Listed or not, with a due date | A 0–10 score beside CVSS |
| Published by | CERT/CC and CISA | FIRST | FIRST | CISA | OWASP |
| Needs local context | Yes | Optional metrics | No | No | Yes |
| Main gap | No severity, no agentic view | Prescribes no action | Says nothing about impact | Covers only known exploitation of CVEs | Uncalibrated; new |

- **[[FIRST - CVSS v4.0|CVSS v4.0]]:** CERT/CC describes SSVC as complementary to CVSS, not a replacement. Technical Impact resembles the CVSS base idea of severity, and CVSS v4.0 has its own supplemental Automatable metric. With BOD 19-02 revoked, CISA says federal civilian agencies are no longer required to use CVSS for prioritization.
- **EPSS:** It predicts, while SSVC's Exploitation records what has happened. CERT/CC documents ways to feed EPSS into a custom table. Neither the CISA tree nor the BOD 26-04 table uses it.
- **KEV:** A direct input to the BOD 26-04 table. In Vulnrichment, a KEV listing sets Exploitation to active.
- **[[OWASP - AIVSS|OWASP AIVSS]]:** Its optional Level 2 track uses the BOD 26-04 table, not the CISA tree or the CERT/CC deployer table. For findings in the highest agentic class (A2), it moves the recommended timeline up one tier and reports the unmodified result beside it. That step is AIVSS policy, not CISA's.

For a team trialling AIVSS beside CVSS, SSVC is the third piece: CVSS gives severity, AIVSS adjusts it for agentic behavior, and SSVC turns the finding into an action.

## Evaluation

### Fit

- **Dependency scanning:** Strong. Findings carry CVE IDs, so most inputs can be fetched automatically.
- **Cloud security findings:** Strong for vulnerable workloads, since these tools often know exposure. Weaker for misconfigurations, which have no CVE.
- **Code scanning:** Partial. The questions are useful, but every value is your own assessment.
- **Agentic systems:** Partial. SSVC sets urgency for the underlying flaw, and AIVSS covers what makes it worse in an agent.

### Risks & Limitations

| Risk | Likelihood | Impact | Mitigation |
|---|---|---|---|
| Mission impact is guessed or inflated | High | High | Decide it once per service, with the owner; review yearly |
| Published values are missing or old | Medium | Medium | Flag assumed values; show the timestamp |
| Exposure data is wrong | Medium | High | Use more than one source; if any says exposed, treat it as exposed |
| BOD 26-04 deadlines adopted without the staff to meet them | Medium | Medium | Measure against past findings before committing |
| Results presented as BOD 26-04 compliance by an organization it does not bind | Low | Medium | Call it a reference timeline |
| Different SSVC tables confused with each other | Medium | Medium | Store the table name and version with every outcome |

### Open Questions

- [ ] How complete is Vulnrichment coverage? BOD 26-04 says CISA publishes values for every CVE ID, but the Vulnrichment README says new and recent CVEs, and CVE-2015-0001 had no CISA container when checked. Measure it against your own backlog.
- [ ] Will Vulnrichment move from the 2.0.3 format to the current CERT/CC selection format, and when?
- [ ] Does the CISA web calculator match the guide? Its page source holds older wording for some definitions, including private evidence of exploitation under PoC. Use the guide where they differ.
- [ ] Is the `SSVCv2/` vector string formally specified anywhere?
- [ ] Do the scanning and ticketing tools already in use show SSVC values or BOD 26-04 timelines? Ask the vendors.
- [ ] Do the hosted calculators send inputs to a server? Check the network traffic in a browser.
- [ ] Does the NonCommercial term on the CERT/CC documentation affect reusing its text in internal standards?

## Verdict

**Adopt** for findings with a CVE ID, starting with the BOD 26-04 table as a reference policy. Most of its inputs are free public data, its 16 rows fit on one page, and it gives dates. Add the CISA tree or the CERT/CC deployer table for services where mission or public harm should change the answer.

**Trial** for code scanning findings, cloud misconfigurations and agentic findings, where the team supplies the values and consistency is unproven.

What would change this: poor Vulnrichment coverage of the team's real backlog, or exposure data too unreliable to use, would move the CVE case back to trial.

Confidence is high on the CISA tree, the BOD 26-04 table and the Vulnrichment format, which were read from CISA's and CERT/CC's own sources on 31 December 2026. It is lower on effort and tool support, which were not tested.

## References

1. [Stakeholder-Specific Vulnerability Categorization (SSVC)](https://www.cisa.gov/stakeholder-specific-vulnerability-categorization-ssvc) — CISA, primary, accessed 2026-12-31
2. [CISA Stakeholder-Specific Vulnerability Categorization Guide (PDF)](https://www.cisa.gov/sites/default/files/publications/cisa-ssvc-guide%20508c.pdf) — CISA, November 2022, primary, accessed 2026-12-31
3. [SSVC Calculator](https://www.cisa.gov/ssvc-calculator) — CISA, primary tool, accessed 2026-12-31
4. [BOD 26-04: Prioritizing Security Updates Based on Risk](https://www.cisa.gov/news-events/directives/bod-26-04-prioritizing-security-updates-based-risk) — CISA, primary, accessed 2026-12-31
5. [BOD 26-04 Table 1: Remediation Timelines (image)](https://www.cisa.gov/sites/default/files/2026-06/BOD_26-04_Table_1_Remediation_Timelines_0.png) — CISA, primary, accessed 2026-12-31
6. [BOD 26-04: Implementation Guidance](https://www.cisa.gov/news-events/directives/bod-26-04-implementation-guidance-prioritizing-security-updates-based-risk) — CISA, updated 10 December 2026, primary, accessed 2026-12-31
7. [Known exploited vulnerabilities: criteria and guidance](https://www.cisa.gov/known-exploited-vulnerabilities) — CISA, primary, accessed 2026-12-31
8. [cisagov/vulnrichment](https://github.com/cisagov/vulnrichment) — CISA, README, flowcharts and sample records, primary, accessed 2026-12-31
9. [CVE Services API record for CVE-2024-3400](https://cveawg.mitre.org/api/cve/CVE-2024-3400) — CVE Program, primary, accessed 2026-12-31
10. [SSVC documentation](https://certcc.github.io/SSVC/) — CERT/CC, primary, read from the repository source, accessed 2026-12-31
11. [CERTCC/SSVC repository](https://github.com/CERTCC/SSVC) — CERT/CC, tables, schemas, license and [releases](https://github.com/CERTCC/SSVC/releases), primary, accessed 2026-12-31
12. [CISA Coordinator table 2.0.3 (CSV)](https://github.com/CERTCC/SSVC/blob/main/data/csv/cisa/cisa_coordinator_2_0_3.csv) and [BOD 26-04 table 1.0.0 (CSV)](https://github.com/CERTCC/SSVC/blob/main/data/csv/cisa/cisa_bod_26_04_1_0_0.csv) — CERT/CC, used to cross-check both tables, accessed 2026-12-31
13. [How to use the CISA Response Timeline SSVC decision tree](https://certcc.github.io/SSVC/howto/cisa_response/) — CERT/CC, primary, accessed 2026-12-31
14. [Prioritizing Vulnerability Response: SSVC (Version 2.0)](https://www.sei.cmu.edu/library/prioritizing-vulnerability-response-a-stakeholder-specific-vulnerability-categorization-version-20/) — SEI, 30 April 2021, abstract page only, accessed 2026-12-31
15. [certcc-ssvc on PyPI](https://pypi.org/project/certcc-ssvc/) — CERT/CC, primary, accessed 2026-12-31
16. [Exploit Prediction Scoring System (EPSS)](https://www.first.org/epss/) — FIRST, primary, accessed 2026-12-31
17. [OWASP AIVSS v1.0 (PDF)](https://aivss.owasp.org/assets/OWASP-AIVSS-v1.0.pdf) — OWASP, Section 7.3 on the Level 2 track, accessed 2026-12-31

## Related Notes

- [[OWASP - AIVSS|OWASP AIVSS]]
- [[FIRST - CVSS v4.0|CVSS v4.0]]
