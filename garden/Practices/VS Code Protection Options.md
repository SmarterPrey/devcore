---
type: practice
updated: 2026-12-31
tags: [practice, vscode, comparison, security, supply-chain, mcp]
---

# VS Code Protection Options

A comparison of products that protect a developer's use of VS Code: where each one is installed, what the free tier includes, and what it covers. For the settings themselves, see [[VS Code Configuration Management]].

**In short**

- **No product does it all.** Only device policy, delivered by MDM, can enforce VS Code settings.
- **Four paid products document blocking of malicious extensions:** Socket Firewall Enterprise, Endor Labs, Aikido Device Protection and JFrog Curation. No free tier clearly includes it.
- **Malicious npm and Python packages can be blocked for free**, without a token, by Aikido Safe Chain or Socket Firewall Free.
- **MCP servers are best controlled with Copilot's managed allowlist.** Most products here only list the MCP servers in use.
- **Chainguard, ActiveState, Sonatype and Wiz CLI are not documented to block extensions.** They protect other things.

## Three places to put protection

| Method | What is installed | Strength | Weakness |
|---|---|---|---|
| **Policy** | Nothing. MDM or GitHub delivers settings | Free, and the only way to enforce settings | Follows your list. It cannot tell whether an extension is malicious |
| **Proxy or registry** | A server or cloud service. Devices are pointed at it | Checks each download, with no agent | Anything that skips the proxy is not checked |
| **Device agent** | Software on every machine | Sees installs from many tools | Must be deployed, updated and trusted on every machine |

A **command wrapper** is a lighter version of the agent. It is a small tool that runs in front of commands such as `npm`, and protects only the commands it wraps.

## What can go wrong, and what stops it

| Risk | What stops it |
|---|---|
| A malicious extension, or a bad update to a good one | Extension allowlist, or a gallery proxy or agent that checks extensions |
| Malicious code bundled inside an extension | The same controls. Package firewalls do not see it, because it arrives inside the extension |
| A malicious package installed in the terminal, by an extension or by an AI agent | Package firewall, wrapper or curated registry |
| A local MCP server started with `npx` or `uvx` | MCP allowlist for which server runs, and a package control for the code it downloads |
| A remote MCP server that takes data | MCP allowlist or a network block. Package tools do not see it |
| A malicious agent skill | Reviewed skills, or a tool that checks skills |
| Someone weakening a VS Code setting | Device policy only |

## Coverage

"Blocks" means it stops the install or use. "Lists" means it only reports. A dash means no such feature was found in the vendor's public pages, which does not prove there is none.

| Option | Extension malware | Package malware | MCP servers | Agent skills | VS Code settings |
|---|---|---|---|---|---|
| **VS Code device policy** | Blocks what is not listed | – | Blocks in the editor, partly in agent sessions | – | **Enforces** |
| **Copilot managed settings** | – | – | Blocks what is not listed | Can limit to approved plugins | Copilot settings only |
| **Socket Firewall Free** | – | Blocks | – | – | – |
| **Socket Firewall Enterprise** | Blocks | Blocks | – | – | – |
| **Aikido Safe Chain** | – | Blocks | – | – | – |
| **Aikido Device Protection** | Blocks | Blocks | Lists. Can block single tools | Checks Skills.sh | – |
| **Endor Labs** | Blocks | Blocks | Can block tool calls | Lists | Sets the gallery address only |
| **JFrog Curation** | Blocks | Blocks | Claims to block | Claims to block | – |
| **Sonatype Firewall** | – | Blocks | – | – | – |
| **Chainguard Libraries** | – | Supplies vetted packages | – | Supplies vetted skills (beta) | – |
| **ActiveState** | – | Supplies vetted packages | – | – | – |
| **Wiz CLI** | – | Reports on scanned code | – | – | – |
| **Wiz Workstation Sensor** (preview) | Lists | Blocks npm and PyPI | Lists | Lists | – |

Sonatype Firewall also checks AI models from Hugging Face, and JFrog advertises the same.

## Where it installs, cost and sign-in

The [[Decisions]] note rules out stored tokens, keys and passwords, so sign-in decides several of these.

| Option | Where it installs | Free tier | Sign-in | Fits the no-token rule? |
|---|---|---|---|---|
| **VS Code device policy** | MDM or a file. No agent | Free | None | Yes |
| **Copilot managed settings** | GitHub repository, MDM or a file | Included with Copilot Business or Enterprise | GitHub account | Yes |
| **Socket Firewall Free** | Command wrapper on each machine | Yes. Blocks confirmed malware | None | Yes |
| **Socket Firewall Enterprise** | A proxy you host, plus device policy or DNS | No | API token on the proxy | No |
| **Aikido Safe Chain** | Command wrapper with a local proxy | Yes. Includes a 48-hour hold on new versions | None | Yes |
| **Aikido Device Protection** | Agent and local certificate on each device | 2 users, with npm and PyPI. Extension monitoring costs extra per device | Token in the install command | No |
| **Endor Labs Package Firewall** | Script by MDM, using a cloud proxy | No | API key on each device, readable by any local user | No |
| **JFrog Curation** | Artifactory, plus an edited file on each device | None found. Trial only | None for the extension gallery. The command-line tool uses a token | Partly |
| **Sonatype Firewall** | Repository proxy or web gateway | No. From $4,800 a year | Not found | Ask the vendor |
| **Nexus Community Edition** | A repository you host | Yes, but without malware blocking | Your own accounts | Depends on setup |
| **Chainguard Libraries** | Package managers point at its registry | Yes. 5 users and 50,000 downloads a month | Browser login, OIDC for pipelines, or a pull token | Yes, without pull tokens |
| **ActiveState** | Nexus or Artifactory, which you must already have | No. Listed from $25,000 a year | Username and password | No |
| **Wiz CLI** | A command, on a machine or in a pipeline | None found | Not confirmed. Its documentation could not be read | Ask the vendor |
| **Wiz Workstation Sensor** | Agent by MDM, Windows and macOS | None found | Not confirmed | Ask the vendor |

## What to know about each

**Socket.** The best fit for blocking malicious extensions through a proxy, because it works with VS Code's own policy. The free version covers packages only. Setup is in [[VS Code Configuration Management]].

**Endor Labs.** It offers two setups. One uses VS Code's gallery policy, which `code --install-extension` ignores. The other edits a VS Code file, which covers that command, but on macOS it re-signs VS Code and causes keychain prompts.

**Aikido.** Two separate products. Safe Chain is a free wrapper for JavaScript and Python package managers. Device Protection is an agent with the widest coverage here. It does not remove malware already on a device, and it misses an extension that VS Code reinstalls from its local cache. Blocking whole MCP servers is listed as coming soon.

**JFrog.** Two limits matter. It does not support VS Code's gallery policy, so a file must be edited on each device. VS Code updates overwrite that file, so JFrog tells you to turn updates off, which delays security fixes. Its blocking guide uses Open VSX, while its repository guide says VS Code may refuse to install extensions from there because it cannot verify the signature. Test this first. It makes most sense for a team that already runs Artifactory.

**Sonatype.** Strong for packages and AI models, but its list of supported formats has no VS Code extensions. Its free tools, Nexus Community Edition and Sonatype Guide, do not block malware.

**Chainguard.** It replaces the source rather than checking downloads: packages come from its own vetted and often rebuilt collection. It has the most generous free tier for packages, with a fixed 7-day hold on new versions.

**ActiveState.** A similar idea to Chainguard, sold to larger organizations. It says it uses no IDE plugins or extensions. Its price page gives two different sets of figures, so confirm the price.

**Wiz.** Wiz CLI scans code, container images and infrastructure files. It protects what you build, not the editor. The Workstation Sensor is the Wiz product that fits this question. It lists extensions, MCP servers and skills, and blocks npm and PyPI packages.

## Recommended combination

**Start here. It needs no agent and no stored token.**

1. **Device policy** for the extension allowlist, the update delay and VS Code settings.
2. **Copilot managed settings** for the MCP allowlist.
3. **One package control:** Aikido Safe Chain for its hold on new versions, or Socket Firewall Free to stay with a vendor already in use. Do not run both, because each wraps the same commands.

This leaves one gap: nothing checks whether an *approved* extension has turned malicious, beyond Microsoft's own scanning. The update delay lowers that risk.

**If that gap has to be closed,** compare Socket Firewall Enterprise with Aikido Device Protection. Choose Socket to avoid an agent, or Aikido to also cover browsers, other editors and AI tool use. Both need an exception to the no-token rule.

**If you already own a platform,** start with what it offers: Curation for Artifactory, Firewall for Nexus, or the Workstation Sensor for Wiz.

## Open questions

- Do the free wrappers catch `npx` and `uvx` when VS Code starts an MCP server itself, and not from a terminal? Test before relying on them.
- Does the free tier of Aikido Device Protection block extensions, or only list them?
- How do Wiz CLI, the Wiz sensor and Sonatype Firewall sign in? Is there an option without a stored secret?
- Can JFrog block extensions from Microsoft's Marketplace, or only from Open VSX?

This comparison comes from vendor documentation and price pages read on 2026-12-31. None of the products was tested. Preview features and prices change often.

## Sources

- Aikido: [Device Protection](https://help.aikido.dev/aikido-device-protection), [supported ecosystems](https://help.aikido.dev/aikido-device-protection/miscellaneous-aikido-endpoint/supported-ecosystems), [Safe Chain](https://github.com/AikidoSec/safe-chain), [pricing](https://www.aikido.dev/pricing), [plan coverage](https://www.aikido.dev/blog/endpoint-security-for-developer-devices)
- ActiveState: [setup](https://docs.activestate.com/curated-catalog/getting-started), [IDEs](https://www.activestate.com/platform/integrations/ides), [pricing](https://www.activestate.com/pricing)
- Chainguard: [Libraries](https://www.chainguard.dev/products/libraries), [access](https://www.chainguard.dev/docs/chainguard/libraries/introduction/access), [Agent Skills](https://www.chainguard.dev/products/agent-skills), [pricing](https://www.chainguard.dev/pricing)
- Endor Labs: [VS Code extensions](https://docs.endorlabs.com/package-firewall/vscode-extensions), [MDM deployment](https://docs.endorlabs.com/package-firewall/mdm-deployment), [agent governance](https://docs.endorlabs.com/agent-governance)
- JFrog: [extension repositories](https://docs.jfrog.com/artifactory/docs/ai-editor-extension-repositories), [curating extensions](https://docs.jfrog.com/security/docs/how-to-curate-vs-code-remote-repositories), [Curation](https://jfrog.com/curation/), [pricing](https://jfrog.com/pricing/)
- Socket: [Firewall Free](https://docs.socket.dev/docs/socket-firewall-free), [pricing](https://socket.dev/pricing), [extension support](https://socket.dev/blog/socket-firewall-editor-extensions)
- Sonatype: [Firewall](https://www.sonatype.com/products/sonatype-repository-firewall), [formats](https://help.sonatype.com/en/formats.html), [pricing](https://www.sonatype.com/products/pricing)
- Wiz: [CLI](https://www.wiz.io/lp/wiz-cli), [Workstation Sensor](https://www.wiz.io/blog/wiz-workstation-sensor-public-preview), [Supply Chain Gateway](https://www.wiz.io/blog/introducing-wiz-supply-chain-gateway)
