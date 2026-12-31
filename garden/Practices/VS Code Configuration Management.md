---
type: practice
updated: 2026-12-31
tags: [practice, vscode, policy, mcp, security, supply-chain]
---

# VS Code Configuration Management

How an organization enforces settings in VS Code, and which settings to enforce first. Two goals drive the choices here: stop malicious extensions from being installed, and control which MCP servers can run.

**In short**

- Use **device policies**, delivered by Intune or another MDM, for the editor itself, including extensions.
- Use **Copilot managed settings** for the MCP allowlist. VS Code's own MCP policies do not reach every kind of agent session.
- Block unapproved extensions with the `AllowedExtensions` policy. Socket can also block malicious ones, but only with its Enterprise firewall, which needs a stored API token. That conflicts with the no-stored-credentials rule in [[Decisions]].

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

Other products can also block malicious extensions. [[VS Code Protection Options]] compares them.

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

## What to implement

1. **Set a minimum VS Code version.** Use 1.145 or later, where the managed allowlist takes precedence over "Registry only".
2. **Take inventory** of the extensions and MCP servers in use, so the first allowlist does not stop work.
3. **Deploy `AllowedExtensions`** and an update delay by MDM to a pilot group.
4. **Deploy `allowedMcpServers`** through managed settings to the same group.
5. **Test it** with the checks below, then widen the rollout.
6. **Decide on Socket Firewall Enterprise** separately, because of its cost, hosting and token.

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

## Sources

- VS Code: [enterprise policies](https://code.visualstudio.com/docs/enterprise/policies), [extensions](https://code.visualstudio.com/docs/enterprise/extensions), [AI settings](https://code.visualstudio.com/docs/enterprise/manage-ai-settings)
- GitHub: [deploying managed settings](https://docs.github.com/en/copilot/how-tos/administer-copilot/manage-for-enterprise/use-managed-settings/deploy-managed-settings), [MCP allowlist](https://docs.github.com/en/copilot/how-tos/administer-copilot/manage-mcp-usage/configure-enterprise-allowlist), [registry limits](https://docs.github.com/en/copilot/reference/enterprise-administrators/mcp-private-registry-enforcement), [settings reference](https://docs.github.com/en/copilot/reference/enterprise-administrators/enterprise-managed-settings)
- Socket: [editor extension support](https://socket.dev/blog/socket-firewall-editor-extensions), [editor setup](https://docs.socket.dev/docs/socket-firewall-enterprise-registry-mode-setup-downstream), [firewall configuration](https://docs.socket.dev/docs/socket-firewall-enterprise-registry-mode-configuration-reference), [free version](https://docs.socket.dev/docs/socket-firewall-free)
