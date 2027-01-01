# site

Builds the notes in [garden](../garden) into a public website with [Quartz](https://quartz.jzhao.xyz).

## Preview

Needs git and Node.js 22.22 or later.

```sh
site/build.sh --serve
```

Then open http://localhost:8080. The first run downloads Quartz. Run it again to see edits.

## Files

| File | Purpose |
|---|---|
| `build.sh` | Downloads Quartz at a pinned commit and builds the site into `site/public` |
| `check-links.mjs` | Fails the build on a link to a missing note |
| `serve.mjs` | Serves the built site for a preview |
| `quartz.config.yaml` | Title, and which parts of Quartz are on |

`Welcome.md` becomes the home page. A link to a note that does not exist fails the build, and the message names the line. Drawings in `Excalidraw` are left out.

## Publishing

`publish-site.yml` builds the site on each pull request that changes it, and publishes it on each push to `main`. The repository's Pages source must be set to **GitHub Actions**.

The build reads the site's address from the Pages settings. To change it, set the custom domain there, then run `publish-site.yml` by hand.

## Updating Quartz

Change `QUARTZ_COMMIT` in `build.sh` to the commit of a newer release, then check the preview. The weekly package update does not cover it.
