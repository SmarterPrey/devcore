---
type: decisions
updated: 2027-01-01
tags: [decisions]
---

# Decisions

The choices that shape Trellis, each with what was weighed in making it. They are grouped by subject and describe how things are.

## Security

### No stored credentials

**Decision.** No implementation uses an API token, API key or password. One system proves its identity to another through a GitHub App, identity federation or OIDC. Credentials a platform issues for a single run, such as a workflow's own token or an AWS role session, are allowed.

**Considerations.**
- A stored secret has to be protected, rotated and handed to anyone who adopts a unit. A short-lived credential has none of those costs.
- It narrows the choice of tools. A scanner that works only with a stored token cannot be used, even when it is the stronger product.
- A custom GitHub App called from a workflow still needs its private key stored as a secret, so that route is also closed for automation.

### Gate merges and deploys on high and critical vulnerabilities

**Decision.** A change cannot merge, and nothing deploys, while any lockfile has a known vulnerability of high or critical severity or a package confirmed as malware. See [[Dependency gate]].

**Considerations.**
- Checking only what a pull request changes misses vulnerabilities published after a dependency was added. The gate reads every lockfile in full each time.
- Most findings are in transitive packages, so a failure has to say which direct dependency to update, or people cannot act on it.
- Blocking on medium findings would stop work too often for the risk involved. They are reported instead.
- If the advisory service cannot be reached, the gate fails. It closes when it cannot tell.

### Follow the latest version of the supply-chain scanner

**Decision.** The Socket action is not pinned to a version. Socket checks pull requests through its GitHub App and blocks confirmed malware at install time through its keyless firewall. It does not open pull requests on its own.

**Considerations.**
- A security tool is most useful with its newest detections, which argues against pinning.
- Not pinning means trusting the publisher's main branch on every run. That trust is accepted for this one tool.
- Automatic fix pull requests add noise before the team has a routine for reviewing them.

### Scan infrastructure and images with cdk-nag and Amazon ECR

**Decision.** cdk-nag checks every CDK app's finished template. Amazon ECR's basic scanning checks the container images that are deployed. Both report to GitHub code scanning. Findings do not block a merge yet.

**Considerations.**
- Snyk covers both with one tool, but needs a stored token. That rules it out.
- cdk-nag could be added to each app. One shared scanner keeps the apps free of it, and covers a new app without anyone remembering to.
- ECR's basic scanning is free and covers operating system packages only. Enhanced scanning also covers language packages, but is charged for, and the [[Dependency gate]] already covers npm packages. Go code in an image is not covered.
- Images are scanned where they are deployed and not in the pull request, because new vulnerabilities are published for images that have not changed.
- Blocking from the first day would stop all work until every existing finding is handled.

### Update packages with a script

**Decision.** npm packages are updated every week by a script, `.github/scripts/update-deps.sh`. A scheduled Claude Code task runs it and opens one pull request, which a person reviews and merges. Dependabot opens no pull requests. GitHub's security alerts stay on.

**Considerations.**
- A bot that opens a pull request for each update crowds out the ones people open. Each also needs an issue linked and a review.
- A security fix waits for the weekly run unless someone runs the script sooner. The gate still blocks high and critical vulnerabilities, but medium ones depend on someone reading the alerts.
- A release can be bad or malicious on its first day, so the script skips anything less than a week old. A security fix can skip the wait.
- The schedule and its instructions live in Claude, outside the repository, and depend on one person's account. Anyone can still run the script by hand.
- A scheduled GitHub workflow could run the script instead, but by default a pull request opened with a workflow's own token does not start the required checks.
- Major versions and GitHub Actions are listed by the script and updated by hand, because they can need changes here.

### Nothing identifying in the repository

**Decision.** No committed file holds an account number, a resource identifier, a domain the owner runs, or the name of an organization or person. These values are supplied at deploy time. Issues, pull requests and commit messages follow the same rule.

**Considerations.**
- Some of these details can be looked up elsewhere. Collected beside a plan of work, they make a convincing phishing message easier to write.
- GitHub keeps earlier versions of an edited issue, so a detail has to be left out from the start.
- The repository is public, and a unit should be usable by another team without editing out someone else's values.
- Role identifiers are configuration, not credentials, so they can live in GitHub's environment settings.

## Delivery

### One reusable deploy workflow

**Decision.** A single workflow deploys every part. Each part declares itself in a `deploy.json` and keeps its own pre- and post-deploy scripts. See [[Deployment pipeline]].

**Considerations.**
- A workflow per part repeats the same steps and lets them drift, and a new security step has to be added in every copy.
- The shared workflow must not know about any one part, or it stops being reusable. Anything specific lives with the part.
- Parts that others depend on deploy first, in a tier of their own.
- A change that touches every part deploys every part in one run, which is slower than separate workflows.

### Trunk-based development

**Decision.** `main` is the only long-lived branch. Work happens on short-lived branches and merges through a pull request. See [[Trunk-based development]].

**Considerations.**
- A branch per environment means merging every change more than once.
- With one branch, something other than the branch name has to choose the stage. The trigger does: a merge or a release.
- Required checks on `main` mean every change arrives through a pull request, including small ones.

### Production is released by tag and change request

**Decision.** A merge to `main` deploys the dev stage. Production deploys only from a release tag on a commit in `main`, carrying a six-digit change request ID. See [[Releasing to production]].

**Considerations.**
- Every change is rehearsed on the dev stage before it can reach production.
- A tag is a permanent, visible record of what was released and under which approval.
- A tag push cannot carry inputs, so the ID travels in the tag message.
- A release covers one change request, which keeps the approval and the deployed change aligned and means two approvals need two releases.

### Reusable units

**Decision.** Each part of the platform is a directory that can be copied out and deployed on its own. Units share no code.

**Considerations.**
- Someone should be able to take one MCP server without taking the whole repository.
- A little duplication between units is accepted as the price of independence.

### The garden is a public website

**Decision.** Every push to `main` that changes the notes builds them into a website with Quartz and publishes it to GitHub Pages. The whole vault is published except drawings. There is one site, with no dev copy.

**Considerations.**
- The notes use Obsidian links, callouts and diagrams. GitHub Pages does not show all of these on its own, and Quartz is made for them.
- The notes are already public in the repository, so publishing at merge reveals nothing new. Waiting for a release would only delay corrections.
- Quartz is downloaded at a pinned commit and run directly. Its ready-made GitHub Action is new and does not pin the actions it uses.
- The dependency gate does not read Quartz's own lockfile. Socket Firewall still checks its packages for malware, and Quartz only processes this vault.

### Public DNS is code that an administrator deploys

**Decision.** A domain's public Route 53 zone is a CDK stack of its own. An administrator deploys it by hand, once for each domain. The domain name is given at deploy time and is not stored in the code.

**Considerations.**
- A domain has one live zone. The pipeline deploys each part twice, for dev and production, which would create a second zone that nothing uses and that bills monthly.
- A mistake in this zone can stop a website and email together, so it does not change as a side effect of a merge.
- The zone is kept if its stack is deleted. A new zone would get different name servers, and the registrar would have to be changed again.
- Creating the zone in the console is quicker, but leaves no reviewed record of what it should contain.

## Planning and traceability

### GitHub is the only tracker

**Decision.** Issues, a GitHub Project, pull request checks and releases are the whole process. Anything recommended and not done straight away becomes an issue. See [[Issues, sprints and change requests]].

**Considerations.**
- Keeping planning beside the code lets checks enforce the process without any integration or key.
- An idea that is only discussed is lost. An issue keeps it and later shows what delivered it.

### Every pull request links an issue

**Decision.** A pull request into `main` must link at least one issue with a closing keyword. A required check enforces it, and a release is refused if a merged pull request has none.

**Considerations.**
- A reference in a commit message is only text. A pull request link is a relationship that a workflow can read and require.
- Routine package updates need an issue too, which is one more reason to make them in a single pull request.

### Sprints are project iterations

**Decision.** Sprints are a two-week iteration field on the project. Milestones are not used for sprints.

**Considerations.**
- Iterations repeat on a fixed cadence and "current sprint" views roll forward by themselves. Milestones are created and re-filtered by hand.
- Sprint data lives on the project, where a workflow cannot read it, so nothing that must be enforced is stored there.

### Consistent names for sprints and branches

**Decision.** A sprint is named `Sprint MM-DD-YY` after its start date. A branch is named `<github-handle>/<short-description>`.

**Considerations.**
- A date in the sprint name says when it runs without opening it; a counter such as "Sprint 7" does not.
- A handle prefix shows who owns a branch and matches how automation already names its branches.
- New sprints are created with a default name and have to be renamed to the format.

### An unfinished issue needs a status update before it moves sprint

**Decision.** At the end of a sprint, unassigned unfinished issues move to the next sprint automatically. An assigned issue moves only when its assignee gives a status update, which is posted on the issue.

**Considerations.**
- Moving everything automatically hides why work slipped. Requiring the update keeps the reason beside the work.
- Nobody can answer for an unassigned issue, so holding it back would only leave it stranded.
- A scheduled workflow cannot read a project without a stored key, so the steps are run by people under their own sign-in.
- GitHub does not record a change of sprint on the issue, so the script writes a comment and a label.

### A change request is a label on the issue

**Decision.** The change request that approves an issue is recorded as a label, `cr:<six digits>`.

**Considerations.**
- The release has to read it, and a label is readable with the run's own token.
- Only maintainers can set labels, so it is a trustworthy approval record. A line in the issue text can be edited by its author.
- An issue can technically carry more than one such label, so the release checks for the one it was tagged with.

## How the project is built

### Specs come first

**Decision.** A larger change is written as a spec, with requirements, design and tasks, before it is built.

**Considerations.**
- Writing the requirement first exposes open questions while they are cheap to answer.
- Small changes go straight to an issue; a spec for everything would slow work down.

### One source for assistant instructions

**Decision.** Instructions for coding assistants come from one source file, `AGENTS.md`. Claude Code imports it, and a script writes Copilot's copy. A check fails when the two differ. Tool-specific directories for other assistants are not kept.

**Considerations.**
- Several hand-maintained copies drift apart.
- Supporting every assistant's own layout adds structure that most contributors never use.

### Prefer the cloud provider's built-in options

**Decision.** Where a capability exists natively in the cloud platform, including post-quantum protections, the native option is used.

**Considerations.**
- Native options usually cost less to run and need no extra credentials.
- It ties the design more closely to one provider, which is accepted for this project.
