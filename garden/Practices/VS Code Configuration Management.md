---
type: practice
updated: 2026-12-31
tags: [practice, vscode, policy, mcp, comparison, security, supply-chain]
---

# VS Code Configuration Management

How to enforce settings in VS Code, stop malicious extensions and packages, and control which MCP servers run. It covers what can be done with policy alone, and compares the products that add to it.

**In short**

- **Only device policy can enforce VS Code settings.** It is free and needs no agent. Deliver it with Intune or another MDM.
- **Control MCP servers with Copilot managed settings.** VS Code's own MCP policies do not reach every kind of agent session.
- **Start with an extension allowlist.** Socket Firewall Enterprise, Endor Labs, Aikido Device Protection and JFrog Curation can also block malicious extensions. No free tier clearly includes it, and the first three need a stored token, which conflicts with [[Decisions]].
- **Malicious npm and Python packages can be blocked for free**, without a token, by Aikido Safe Chain or Socket Firewall Free.
- **Chainguard, ActiveState, Sonatype and Wiz CLI are not documented to block extensions.** They protect other things.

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

## Three places to put protection

| Method | What is installed | Strength | Weakness |
|---|---|---|---|
| **Policy** | Nothing. MDM or GitHub delivers settings | Free, and the only way to enforce settings | Follows your list. It cannot tell whether an extension is malicious |
| **Proxy or registry** | A server or cloud service. Devices are pointed at it | Checks each download, with no agent | Anything that skips the proxy is not checked |
| **Device agent** | Software on every machine | Sees installs from many tools | Must be deployed, updated and trusted on every machine |

A **command wrapper** is a lighter version of the agent. It is a small tool that runs in front of commands such as `npm`, and protects only the commands it wraps.

## How settings are delivered

| Channel | Where it lives | Applies to | Enforced? |
|---|---|---|---|
| VS Code device policy | Intune, Group Policy, a macOS profile or a Linux file | Everyone on the device | Yes |
| Copilot managed settings, server | `copilot/managed-settings.json` in the enterprise's `.github-private` repository | Users whose Copilot license comes from the enterprise | Yes, once signed in |
| Copilot managed settings, device | MDM values, or a `managed-settings.json` file on the device | Copilot clients on the device | Yes, before sign-in |
| GitHub enterprise or organization policy | Copilot policy pages on GitHub | Licensed Copilot users | Yes, for Copilot access, models and whether MCP is on |
| Repository files | `.vscode/` and `.github/` in a project | Anyone who opens the project | **No.** These are shared defaults and recommendations |

`.github-private` and `.github/` are easily confused. The first is one special repository that GitHub reads as enterprise policy. The second is a folder in an ordinary repository, and nothing in it can restrict a developer's editor.

If the same control is set in several places, GitHub's policy comes first, then Copilot managed settings, then VS Code device policy, then the user's settings. There is one exception: a managed MCP allowlist overrides GitHub's "Registry only" setting. Set each control in one place where possible.

### Device policy locations

| System | How to deliver | Where it lands |
|---|---|---|
| Windows | Import `vscode.admx` and its `.adml` language file into Intune or Group Policy | Registry, under `Software\Policies\Microsoft\VSCode` |
| macOS | Edit the sample `.mobileconfig` and deploy it by MDM | A configuration profile |
| Linux | Deploy a JSON file with Ansible, Puppet or similar | `/etc/vscode/policy.json` (VS Code 1.106 or later) |

Each VS Code release ships its templates in its `policies` folder. Take them from the version you deploy, so that newer policies are included.

### Copilot managed settings locations

| System | MDM | File |
|---|---|---|
| Windows | String values under `HKEY_LOCAL_MACHINE\SOFTWARE\Policies\GitHubCopilot` | `%ProgramFiles%\GitHubCopilot\managed-settings.json` |
| macOS | String values in the `com.github.copilot` preference domain | `/Library/Application Support/GitHubCopilot/managed-settings.json` |
| Linux | Not supported | `/etc/github-copilot/managed-settings.json` |

**Which to choose.** The `.github-private` repository gives review, history and per-team overrides, and changes arrive within about an hour. Device delivery works before sign-in and whichever account is used. Use device delivery for rules that must always hold, and the repository for rules that change often.

## Goal 1: Stop malicious extensions

### Baseline: an allowlist

`AllowedExtensions` blocks every extension that is not listed, and disables a blocked extension that is already installed. It needs no extra product or credential.

```json
{
  "AllowedExtensions": {
    "microsoft": true,
    "github": true,
    "dbaeumer.vscode-eslint": ["3.0.0"]
  },
  "ExtensionsAutoUpdateDelay": 72
}
```

This is the Linux file format. In Intune, Group Policy or a macOS profile, enter the `AllowedExtensions` object as JSON text.

- **Trusting a publisher** (`"github": true`) is easy to run, but accepts every future release, including a compromised one.
- **Pinning versions** is the strictest choice. Ranges are not supported, so each update needs a policy change.
- **`ExtensionsAutoUpdateDelay`** is in hours, and 72 is an example. It delays automatic updates only, giving time for a bad release to be found.

The allowlist does not judge whether an extension is safe. It also trusts the ID a local `.vsix` file declares about itself, so a renamed package can pass.

### Adding Socket

| Socket product | Blocks malicious extensions? |
|---|---|
| Socket VS Code extension | No. It flags risky dependencies in code |
| Socket GitHub app | No. It reviews pull requests |
| Socket Firewall Free | No. It covers package managers such as npm, pip and cargo |
| Socket Firewall Enterprise, registry mode | **Yes**, for the VS Code Marketplace and Open VSX |

The Enterprise firewall is a service you host between VS Code and the Marketplace. It hides or refuses blocked extensions and updates, and can hold back new releases for a set period.

To set it up:

1. Run the firewall in registry mode, with a route to the VS Code Marketplace.
2. Set the `ExtensionGalleryServiceUrl` device policy to `https://<FIREWALL_HOST>/vscode/vscode/gallery`.
3. Make sure devices trust the firewall's certificate.
4. Close the bypass. The `code --install-extension` command ignores the policy and goes straight to Microsoft. Point `marketplace.visualstudio.com` at the firewall in DNS and add that name to the route's `domains`. Block `*.gallery.vsassets.io`, `*.gallerycdn.vsassets.io` and `*.vscode-unpkg.net` on the devices.
5. Set `fail_open_unscanned: false`. By default, extensions Socket has not scanned are allowed with a warning.

Before choosing it:

- **It needs a stored Socket API token.** No tokenless option was found in Socket's documentation. Adopting it means making an exception to the rule in [[Decisions]].
- With the policy, users must sign in with a GitHub Enterprise account or a Copilot Business or Enterprise seat. The DNS method does not need this.
- Socket documents no control over a `.vsix` file already on disk, and no removal of installed extensions. Keep `AllowedExtensions` in place as well.

Microsoft's private marketplace is another way to serve only chosen extensions. It has the same account requirement. It limits the choice of extensions, and does not replace Socket's malware checks.

## Goal 2: Control MCP servers

### Recommended: a managed allowlist

Set this in Copilot managed settings. It covers VS Code, Copilot CLI, the GitHub Copilot app and JetBrains IDEs.

```json
{
  "allowedMcpServers": [
    { "serverUrl": "https://<MCP_HOST>/*" },
    { "serverCommand": ["npx", "-y", "<PACKAGE>@<VERSION>"] }
  ],
  "deniedMcpServers": [
    { "serverUrl": "https://<BLOCKED_HOST>/*" }
  ]
}
```

- Match remote servers by `serverUrl` and local servers by `serverCommand`. The command must match exactly, including every argument.
- Avoid `serverName`. Users choose that name, so it proves nothing.
- A deny rule always beats an allow rule. An empty allowlist blocks everything except built-in servers.
- For MDM delivery, each key is a separate string value holding JSON text.

### Other controls

| Control | Use it for | Limit |
|---|---|---|
| `ChatMCP` device policy (1.99) | Turning MCP off (`none`) or limiting it to the registry (`registry`) | Agent sessions can still find and run servers on their own |
| `ChatAllowedMcpServers`, `ChatDeniedMcpServers` (1.130) | The same allow and deny rules, as device policy | Does not reach every agent session |
| `ChatAllowManagedMcpServersOnly` (1.132) | Using only the managed allowlist | Same limit |
| `McpGalleryServiceUrl` (1.101) | Pointing VS Code at your own registry | Controls discovery. It is not a block |
| "Registry only" on GitHub | A catalog of approved servers | Public preview. Matches on name only, so users can bypass it by editing a file |

GitHub recommends the managed allowlist over "Registry only". A registry is still useful as the catalog where developers find approved servers. See [[Agentic infrastructure overview]].

### What the allowlist does not stop

- **GitHub's built-in MCP server.** It is exempt from both lists. If you host your own GitHub MCP server and want the public one blocked, the allowlist alone will not do it. Test this case, and consider a network block.
- **Copilot cloud agent running on GitHub Actions**, which does not support these keys.
- **Claude and Codex sessions in VS Code**, which do not follow Copilot's MCP controls. Any managed setting turns these sessions off by default. Allowing them again reopens the gap.
- **An extension that makes its own network connections.** Only the extension allowlist or a network control covers that.

## Products compared

### Coverage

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

### Where it installs, cost and sign-in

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

### What to know about each

**Socket.** The best fit for blocking malicious extensions through a proxy, because it works with VS Code's own policy. The free version covers packages only. Setup is described under goal 1.

**Endor Labs.** It offers two setups. One uses VS Code's gallery policy, which `code --install-extension` ignores. The other edits a VS Code file, which covers that command, but on macOS it re-signs VS Code and causes keychain prompts.

**Aikido.** Two separate products. Safe Chain is a free wrapper for JavaScript and Python package managers. Device Protection is an agent with the widest coverage here. It does not remove malware already on a device, and it misses an extension that VS Code reinstalls from its local cache. Blocking whole MCP servers is listed as coming soon.

**JFrog.** Two limits matter. It does not support VS Code's gallery policy, so a file must be edited on each device. VS Code updates overwrite that file, so JFrog tells you to turn updates off, which delays security fixes. Its blocking guide uses Open VSX, while its repository guide says VS Code may refuse to install extensions from there because it cannot verify the signature. Test this first. It makes most sense for a team that already runs Artifactory.

**Sonatype.** Strong for packages and AI models, but its list of supported formats has no VS Code extensions. Its free tools, Nexus Community Edition and Sonatype Guide, do not block malware.

**Chainguard.** It replaces the source rather than checking downloads: packages come from its own vetted and often rebuilt collection. It has the most generous free tier for packages, with a fixed 7-day hold on new versions.

**ActiveState.** A similar idea to Chainguard, sold to larger organizations. It says it uses no IDE plugins or extensions. Its price page gives two different sets of figures, so confirm the price.

**Wiz.** Wiz CLI scans code, container images and infrastructure files. It protects what you build, not the editor. The Workstation Sensor is the Wiz product that fits this question. It lists extensions, MCP servers and skills, and blocks npm and PyPI packages.

## What to implement

These steps need no paid product, agent or stored token.

1. **Set a minimum VS Code version.** Use 1.145 or later, where the managed allowlist takes precedence over "Registry only".
2. **Take inventory** of the extensions and MCP servers in use, so the first allowlist does not stop work.
3. **Deploy `AllowedExtensions`** and an update delay by MDM to a pilot group.
4. **Deploy `allowedMcpServers`** through managed settings to the same group.
5. **Add one package control:** Aikido Safe Chain for its hold on new versions, or Socket Firewall Free to stay with a vendor already in use. Do not run both, because each wraps the same commands.
6. **Test it** with the checks below, then widen the rollout.

### The gap that remains

Nothing checks whether an *approved* extension has turned malicious, beyond Microsoft's own scanning. The update delay lowers that risk.

**If that gap has to be closed,** compare Socket Firewall Enterprise with Aikido Device Protection. Choose Socket to avoid an agent, or Aikido to also cover browsers, other editors and AI tool use. Both need an exception to the no-token rule.

**If you already own a platform,** start with what it offers: Curation for Artifactory, Firewall for Nexus, or the Workstation Sensor for Wiz.

## Checking that it works

Run **Developer: Policy Diagnostics** in VS Code. It lists each policy, its source and its value. Review the report before sharing it, because it contains account details. **Developer: Sync Account Policy** forces a refresh.

| Test | Expected result |
|---|---|
| Install an extension that is not listed, in the editor | Blocked |
| Install it with `code --install-extension` | Blocked |
| Install it from a `.vsix` file | Blocked |
| Add an unlisted MCP server in `.vscode/mcp.json` | Does not run |
| Install an allowed extension that brings its own MCP server | The server does not run unless listed |
| Use an unlisted MCP server in a Copilot agent session | Does not run |
| Use the built-in GitHub MCP server | Record the result, because it is exempt |

A mistake in a policy's JSON has opposite effects. VS Code ignores a broken `AllowedExtensions` value, so **every extension is allowed**. A broken MCP allowlist in managed settings blocks every server except built-in ones.

## Open questions

- Do the tests above pass on the VS Code versions in use? These controls were checked against documentation and VS Code 1.151.1's own policy definitions, not on a managed device.
- Is there a supported way to turn off the built-in GitHub MCP server?
- Is Socket's extension blocking worth an exception to the no-token rule?
- Do the free wrappers catch `npx` and `uvx` when VS Code starts an MCP server itself, and not from a terminal? Test before relying on them.
- Does the free tier of Aikido Device Protection block extensions, or only list them?
- How do Wiz CLI, the Wiz sensor and Sonatype Firewall sign in? Is there an option without a stored secret?
- Can JFrog block extensions from Microsoft's Marketplace, or only from Open VSX?

This note comes from vendor documentation and price pages read on 2026-12-31. None of the products was tested. Preview features and prices change often.

## Sources

- VS Code: [enterprise policies](https://code.visualstudio.com/docs/enterprise/policies), [extensions](https://code.visualstudio.com/docs/enterprise/extensions), [AI settings](https://code.visualstudio.com/docs/enterprise/manage-ai-settings)
- GitHub: [deploying managed settings](https://docs.github.com/en/copilot/how-tos/administer-copilot/manage-for-enterprise/use-managed-settings/deploy-managed-settings), [MCP allowlist](https://docs.github.com/en/copilot/how-tos/administer-copilot/manage-mcp-usage/configure-enterprise-allowlist), [registry limits](https://docs.github.com/en/copilot/reference/enterprise-administrators/mcp-private-registry-enforcement), [settings reference](https://docs.github.com/en/copilot/reference/enterprise-administrators/enterprise-managed-settings)
- Aikido: [Device Protection](https://help.aikido.dev/aikido-device-protection), [supported ecosystems](https://help.aikido.dev/aikido-device-protection/miscellaneous-aikido-endpoint/supported-ecosystems), [Safe Chain](https://github.com/AikidoSec/safe-chain), [pricing](https://www.aikido.dev/pricing), [plan coverage](https://www.aikido.dev/blog/endpoint-security-for-developer-devices)
- ActiveState: [setup](https://docs.activestate.com/curated-catalog/getting-started), [IDEs](https://www.activestate.com/platform/integrations/ides), [pricing](https://www.activestate.com/pricing)
- Chainguard: [Libraries](https://www.chainguard.dev/products/libraries), [access](https://www.chainguard.dev/docs/chainguard/libraries/introduction/access), [Agent Skills](https://www.chainguard.dev/products/agent-skills), [pricing](https://www.chainguard.dev/pricing)
- Endor Labs: [VS Code extensions](https://docs.endorlabs.com/package-firewall/vscode-extensions), [MDM deployment](https://docs.endorlabs.com/package-firewall/mdm-deployment), [agent governance](https://docs.endorlabs.com/agent-governance)
- JFrog: [extension repositories](https://docs.jfrog.com/artifactory/docs/ai-editor-extension-repositories), [curating extensions](https://docs.jfrog.com/security/docs/how-to-curate-vs-code-remote-repositories), [Curation](https://jfrog.com/curation/), [pricing](https://jfrog.com/pricing/)
- Socket: [Firewall Free](https://docs.socket.dev/docs/socket-firewall-free), [pricing](https://socket.dev/pricing), [extension support](https://socket.dev/blog/socket-firewall-editor-extensions), [editor setup](https://docs.socket.dev/docs/socket-firewall-enterprise-registry-mode-setup-downstream), [firewall configuration](https://docs.socket.dev/docs/socket-firewall-enterprise-registry-mode-configuration-reference)
- Sonatype: [Firewall](https://www.sonatype.com/products/sonatype-repository-firewall), [formats](https://help.sonatype.com/en/formats.html), [pricing](https://www.sonatype.com/products/pricing)
- Wiz: [CLI](https://www.wiz.io/lp/wiz-cli), [Workstation Sensor](https://www.wiz.io/blog/wiz-workstation-sensor-public-preview), [Supply Chain Gateway](https://www.wiz.io/blog/introducing-wiz-supply-chain-gateway)
