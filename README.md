# AnderEnder Homebrew Tap

A [Homebrew](https://brew.sh) tap for the CLI tools published under
[github.com/AnderEnder](https://github.com/AnderEnder). Formulae install
**prebuilt release binaries** — no Rust toolchain required — on macOS, both
Apple Silicon and Intel.

## Install

```sh
# one-time
brew tap AnderEnder/tap

# install
brew install rss-cli                  # short form
# or, collision-proof against homebrew-core:
brew install AnderEnder/tap/rss-cli
```

Upgrade / remove:

```sh
brew upgrade rss-cli
brew uninstall rss-cli && brew untap AnderEnder/tap
```

## Available formulae

| Formula | Binary | Upstream | Install |
|---|---|---|---|
| `rss-cli` | `rss` | [AnderEnder/rss-cli](https://github.com/AnderEnder/rss-cli) | `brew install AnderEnder/tap/rss-cli` |

> More tools (e.g. `s3find-rs`, `aws-mfa-session`) drop in via the template
> below — they already ship the same release-asset convention.

## How it works

Every tool ships macOS release assets named `<binary>-<arch>-osx.tar.gz`, with
`arch ∈ {aarch64, x86_64}`. Each archive contains the bare executable at its
root. Formulae therefore select the right asset with `on_macos` × `on_arm`/
`on_intel` and `bin.install "<binary>"`.

Formulae **declare `version` explicitly.** Homebrew mis-parses the version from
x86_64 asset names (e.g. `rss-x86_64-osx.tar.gz` → `64-osx`), so it cannot be
inferred from the per-arch URLs — without a `version` stanza, Intel Macs would
report a garbage version and never upgrade. CI audits with `--except=version`
to skip the resulting (false-positive) "redundant version" check; the `test`
block re-verifies the declared version against `<binary> --version`.

## Updating a formula (automated)

A new upstream release should open a bump PR automatically; hand-editing is the
fallback, not the steady state.

### In the tap

`scripts/update-formula.sh <formula> <tag>` retargets every download URL to the
new tag, keeps the `version` stanza in sync, and recomputes each `sha256` by
downloading the published assets (verifying every checksum was rewritten). It
derives the repo and asset list from the formula's own `url` lines, so it needs
no per-tool config:

```sh
scripts/update-formula.sh rss-cli v0.1.1
```

`.github/workflows/bump.yml` runs that script and opens a PR. It triggers on a
`repository_dispatch` (type `release`) from a tool's release workflow, or
manually via **Actions → bump → Run workflow** (pass `formula` + `tag`).

### Wiring upstream

In each tool repo's release workflow, after the assets are uploaded, notify the
tap:

```yaml
  notify-tap:
    needs: [release]            # whatever job uploads the assets
    runs-on: ubuntu-latest
    steps:
      - name: Trigger Homebrew tap bump
        env:
          GH_TOKEN: ${{ secrets.TAP_DISPATCH_TOKEN }}   # PAT with repo scope on homebrew-tap
        run: |
          gh api repos/AnderEnder/homebrew-tap/dispatches \
            -f event_type=release \
            -F client_payload[formula]=rss-cli \
            -F client_payload[tag]=${{ github.ref_name }}
```

**Three settings are required** (none can live in a file):

1. `TAP_DISPATCH_TOKEN` — a PAT with `repo` scope on `homebrew-tap`, added as a
   secret **in each tool repo**, so the tool's release workflow can fire the
   dispatch.
2. `BUMP_PR_TOKEN` — a PAT with `repo` scope, added as a secret **in
   `homebrew-tap`**, and passed to `create-pull-request`. This is required, not
   optional: a PR opened with the default `GITHUB_TOKEN` does **not** trigger
   other workflows, so `tests.yml` would skip every automated bump PR. The PAT
   makes bump PRs run CI like any other. (The two PATs may be the same token if
   it has write access to all the relevant repos.)
3. In `homebrew-tap`: **Settings → Actions → General → Workflow permissions →
   "Allow GitHub Actions to create and approve pull requests."**

## Adding a new tool

```sh
# scaffold Formula/<formula>.rb with real checksums for <tag>
scripts/new-formula.sh s3find-rs AnderEnder/s3find-rs s3find v0.5.0
```

Then:

1. Set a real `desc` in the generated formula.
2. Add the `notify-tap` step above to that tool's release workflow.

That's it — `update-formula.sh` needs no registration; it derives the repo and
assets from the formula's `url` lines. From then on, automation covers it.

## CI

`.github/workflows/tests.yml` runs on every push to `main` and every PR. On
arm macOS and Intel macOS it registers the checkout as a tap and, for every
formula, runs `brew style`, `brew audit --strict --online --except=version`,
`brew install`, and `brew test`.

Local pre-merge checks:

```sh
brew style AnderEnder/tap
brew audit --strict --online --except=version AnderEnder/tap/rss-cli
brew install --formula --verbose AnderEnder/tap/rss-cli
brew test AnderEnder/tap/rss-cli
```

> Use `--strict --online`, **not** `--new` — `--new` is the homebrew-core
> submission gate and flags things irrelevant to a personal binary tap.
