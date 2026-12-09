# Typst templates for IS journals and conferences

Unofficial [Typst](https://typst.app) templates for submitting manuscripts to
information systems journals and conferences. Each template is a separate
package on [Typst Universe](https://typst.app/universe/).

| Venue | Package | Version | Source |
|-------|---------|---------|--------|
| MIS Quarterly | [`magnificent-misq`](https://typst.app/universe/package/magnificent-misq) | 0.1.0 | [`packages/magnificent-misq`](packages/magnificent-misq) |
| Americas Conference on Information Systems (AMCIS) | [`ambivalent-amcis`](https://typst.app/universe/package/ambivalent-amcis) | 0.1.1 | [`packages/ambivalent-amcis`](packages/ambivalent-amcis) |
| Journal of Management Information Systems | [`jovial-jmis`](https://typst.app/universe/package/jovial-jmis) | 0.1.0 (pending) | [`packages/jovial-jmis`](packages/jovial-jmis) |
| Journal of the Association for Information Systems | [`jaunty-jais`](https://typst.app/universe/package/jaunty-jais) | 0.1.0 (pending) | [`packages/jaunty-jais`](packages/jaunty-jais) |

## Using a template

Start a new paper from Typst Universe:

```sh
typst init @preview/magnificent-misq
```

Or pick the template from the "Start from template" dialog in the Typst web
app. Each package's README documents its options.

## Repository layout

```
packages/<name>/        one self-contained Typst package per venue (typst.toml, README, LICENSE, template/)
scripts/                build, check and publish scripts (wrapped by the Makefile)
.github/workflows/      CI (checks every package) and Release (submits to Typst Universe)
mise.toml               pinned Typst and oxipng versions
```

Packages can't share files on Typst Universe, so each package carries its own
copy of shared pieces such as `apa.csl`. Bundled CSL styles must be unmodified
upstream files. `scripts/csl-sources.tsv` pins each one, and `make check`
verifies it byte for byte.

## Maintaining

Install the toolchain with [mise](https://mise.jdx.dev) (`mise install`).
Docker is optional; it's used to run the official
[typst-package-check](https://github.com/typst/package-check) linter.

```sh
make help                          # list targets
make check PKG=magnificent-misq    # lint, compile, `typst init` test, package-check
make check-all
make thumbnail PKG=...             # regenerate thumbnail.png from page 1
make bump PKG=... V=0.2.0          # set the version in typst.toml, README and template imports
```

Templates import `@preview/<name>:<version>`, which doesn't exist until the
version is published. The scripts copy the package into a local registry under
`build/packages/`, and every compile passes `--package-path build/packages`, so
unreleased versions build normally. To preview a template while editing, run:

```sh
make stage PKG=magnificent-misq
typst watch --package-path build/packages packages/magnificent-misq/template/main.typ
```

Re-run `make stage` after editing the package's library file.

### Releasing to Typst Universe

1. Make the change on a branch, then bump the version (`make bump PKG=... V=x.y.z`) and regenerate the thumbnail if page 1 changed.
2. Merge to `main`.
3. From an up-to-date `main`, run:

   ```sh
   make release PKG=magnificent-misq NOTES="Fix heading spacing."
   ```

   This runs the checks and pushes the tag `magnificent-misq-v0.1.1`. `NOTES`
   is required for updates to an already published package; it becomes the
   GitHub release notes and the PR description.
4. The **Release** workflow checks the package again, attaches a zip to a
   GitHub release, pushes `packages/preview/<name>/<version>` to the
   `typst-packages` fork, and opens the `<name>:<version>` pull request against
   [typst/packages](https://github.com/typst/packages) with its checklist
   filled in. Typst maintainers review and merge it. The package appears on
   Universe up to 30 minutes after the merge.

To see what would be submitted without pushing anything, run
`make publish-dry PKG=...` locally, or start the Release workflow manually
(Actions → Release → Run workflow; dry run is on by default).

`make publish PKG=...` does the submission from your own machine instead of
CI. It requires `gh` to be logged in as the fork's owner.

### One-time setup

The Release workflow needs a `REGISTRY_TOKEN` repository secret from the account
that owns the fork named in `scripts/config.sh` (that account also submitted
earlier versions, which typst/packages expects for updates):

1. Make sure the fork exists: `gh repo fork typst/packages --fork-name typst-packages --clone=false`.
2. Create a **classic** personal access token at
   <https://github.com/settings/tokens/new> with the `public_repo` and
   `workflow` scopes. Fine-grained tokens can't open pull requests on
   typst/packages.
3. `gh secret set REGISTRY_TOKEN --repo rschuetzler/typst-is-templates` and paste the token.

### Adding a template

1. Create `packages/<prefix>-<abbrev>/` with `typst.toml`, the library `.typ`,
   `README.md`, `LICENSE` and `template/main.typ`. Typst's
   [naming rules](https://github.com/typst/packages/blob/main/docs/manifest.md#naming-rules)
   require a non-descriptive prefix in front of the venue abbreviation. The bare
   abbreviation is reserved for official templates.
2. Add any bundled CSL file to `scripts/csl-sources.tsv`, pinned to an upstream commit.
3. Run `make thumbnail PKG=...` and `make check PKG=...`. CI picks up the new package automatically.
4. Add a row to the table above.

## License

Each package states its own license in its `typst.toml` and `LICENSE` file.
