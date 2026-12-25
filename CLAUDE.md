# CLAUDE.md — claude-plugins (catalog)

Project instructions for agentic coding in this repository.

This repo is the **`carlos-plugins` marketplace catalog** and contains no plugin
code. Its content is `.claude-plugin/marketplace.json`, plus the
[shared workflow and action](#shared-workflows) the maintainer's other repos call. Each
plugin lives in its own repository; this one just points at them.

## Distribution model

- **Every plugin entry must use a `url` source over `https://`, pinned to a
  `ref`** — in practice `"ref": "release"`, a branch the plugin repo
  fast-forwards when it releases:

  ```json
  {
    "source": "url",
    "url": "https://github.com/by-carlos/<repo>.git",
    "ref": "release"
  }
  ```

- **Never use a `github` owner/repo source, however natural it looks.** Claude
  Code clones `github` shorthand sources over **SSH** by default
  (`git@github.com:owner/repo.git`) — [documented
  behaviour](https://code.claude.com/docs/en/plugin-marketplaces#private-repositories),
  not a bug. On a machine with no `github.com` entry in `known_hosts` and no key
  in `ssh-agent` — i.e. any fresh install — the clone dies with *"No ED25519
  host key is known for github.com … Host key verification failed."* The
  marketplace-add path probes SSH and falls back to HTTPS, so adding the
  marketplace succeeds and only the install fails, which makes this look like a
  broken plugin rather than a transport problem. An explicit `https://` url
  never touches SSH. `CLAUDE_CODE_PLUGIN_PREFER_HTTPS=1` fixes it too, but it is
  a per-user environment variable and users must not have to set anything. CI
  rejects `github` sources and non-`https://` urls. (Diagnosed 24 Aug 2026 on
  Claude Code 2.1.240; verified by installing the same plugin from both source
  forms and comparing the resulting clone's remote.)
- **Never use a relative-path source** (`"source": "./some-dir"`). It resolves
  against whatever ref the consumer's marketplace clone sits at, which turns
  every merge to `main` here into an immediate release to every user. CI
  rejects it.
- **The README's `marketplace add` line uses the full `https://` URL, and must
  keep doing so.** Don't "simplify" it back to `by-carlos/claude-plugins`. The
  shorthand is not broken — the marketplace path probes SSH and falls back to
  HTTPS, verified with SSH made unavailable — but it is recorded in the user's
  `known_marketplaces.json` as `{"source": "github", "repo": ...}`, so the
  transport is re-decided by an SSH probe on every refresh and ends up differing
  per machine. The full URL is recorded as `{"source": "git", "url": ...}` and is
  fetched identically everywhere. Nothing in CI enforces this line, so it is
  written down here instead.
- **Merging here does not ship a plugin.** A plugin ships when its own repo
  moves `release`. What merging here *does* ship is the catalog itself — adding,
  removing or repointing an entry takes effect on the next
  `/plugin marketplace update`, so keep `main` correct at all times. A
  [shared workflow](#shared-workflows) change takes effect on the caller's next
  run.
- **No versions, tags or releases for the catalog.** Versioning belongs to each
  plugin's `plugin.json`. Don't reintroduce them here. The one exception is the
  `v*` tag of the [shared `gitleaks` action](#gitleaks-action), which says
  nothing about the catalog.
- **[`CHANGELOG.md`](CHANGELOG.md) is dated, not versioned.** It records
  catalog-level changes under a date heading (`## 2026-08-24`), newest first —
  there is no version to number and no `[Unreleased]` section, because nothing
  here is ever released. Add an entry for anything a user or a future maintainer
  would want to find: an added, removed or repointed plugin entry, a change to
  the distribution model, a change to what CI enforces. Skip it for pure
  wording fixes. The date is the day the change reaches `main`; if a PR sits
  open across a date boundary, correct the heading before merging. Nothing in CI
  enforces this.

## Shared workflows

Besides the catalog, this public repo hosts a reusable GitHub Actions workflow
and a composite action that the maintainer's other repos call. A merge to `main`
here reaches every caller of the workflow on its next run. Callers of the action
pin a commit, so a change reaches them only when they move the pin.

### `parent-status.yml`

An open parent in Backlog or Todo moves to In progress when one of its
sub-issues starts. A parent parked in a board-only column that has no matching
issue status is moved too.

When all sub-issues are closed, it closes the parent as completed, then checks
that parent's own parent. It comments once instead of closing when the parent
has an AI prompt heading, has the `needs:user` label, or was reopened after an
automatic close. **A parent with a step left for a person must carry
`needs:user`**, or it closes with its last sub-issue.

A run started by a sub-issue skips a parent in another repository. The timed
run in the parent's own repository catches it, so a caller needs the `schedule`
trigger.

A private caller runs on the self-hosted runner whose label is in its `CI_RUNNER`
repository variable. Public callers, private callers without that variable, and
runs started by Dependabot use GitHub's runners. **A private caller without
`CI_RUNNER` skips the timed run**, because GitHub bills each one as at least a
minute; its issue and manual runs still work. The script uses only `bash`, `curl`
and `jq`, since a self-hosted runner may have no `gh`.

This repository calls it for its own issues from `parent-status-caller.yml`.

Any other caller adds this file on its default branch:

```yaml
name: parent-status
on:
  issues:
    types: [status_changed, closed]
  schedule:
    - cron: "0 0,12 * * *" # 00:00 and 12:00 UTC: finds sub-issues closed in another repository
  workflow_dispatch:
jobs:
  parent:
    permissions:
      issues: write
    uses: by-carlos/claude-plugins/.github/workflows/parent-status.yml@main
```

For a board move to count, the project needs **Sync with issue status** on.
Issue statuses are a GitHub public preview, so the event may change.

### `gitleaks` action

[`.github/actions/gitleaks`](.github/actions/gitleaks/action.yml) scans the whole
git history of the checked-out repository with a pinned gitleaks image. It is an
action and not a workflow because a shared workflow would rename the check that
each caller's branch rules require. The caller keeps its own job name and
`runs-on`, and needs Docker on the runner:

```yaml
    steps:
      - uses: actions/checkout@<commit> # <version>
        with:
          fetch-depth: 0
      - uses: by-carlos/claude-plugins/.github/actions/gitleaks@<commit> # v1.0.0
        with:
          baseline: .gitleaks-baseline.json # leave out when there is no such file
```

It fails on a finding that is not in the baseline, on a shallow checkout, and
when git cannot read the checkout, because gitleaks would then scan nothing and
pass. This repository calls it by path, so a pull request that changes the action
or its image is scanned with what it proposes.

**The image version is in the `Dockerfile` beside the action**, with its digest.
Nothing builds that file; it is there so Dependabot can propose new versions.

**After merging a change to the action or its image, tag the merge commit.**
Callers pin a tagged commit, and Dependabot then offers them only newer tags.
Without a new tag, no caller is offered the change. A caller that pins an
untagged commit is offered every commit to `main` instead.

1. Update `main`, fetch the tags, then run `scripts/check_action_tag.sh`. It says
   whether a tag is missing and prints the two commands, with the commit and next
   number filled in.
2. Choose the number: **patch** for a new scanner version or a fix, **minor** for a
   new optional input, **major** when a caller must change its workflow. The
   script always suggests a patch.
3. Get the maintainer's OK, then run the two commands. Only the maintainer's
   account can push a `v*` tag. Never move or reuse a tag that was pushed.

The [`action tag`](.github/workflows/action-tag.yml) workflow runs the same script
on every push to `main` and once a week. It fails until the tag is pushed, so a
red run right after such a merge is the reminder and not a fault.

## Capturing follow-up work (GitHub issues)

File through `plan-staged-rollout:create-issue`: it and the maintainer's GitHub
ticket template own when to file, the issue body format, labels, and the
Size/Driver discipline. Never write an issue body by hand. That template lives
in the maintainer's own setup; anyone without it files through the web forms
instead. This section adds only what is specific to this repo.

- **Tracker & board:** issues live in `by-carlos/claude-plugins` and go to the
  **"Claude Plugins"** project (project 3). Its priority scale is **P0–P4**.
- **Route by subject, not by convenience.** Only catalog-level issues belong
  here — a missing or misdescribed entry, a source that won't resolve, a broken
  install command in the README. Anything about a plugin's *behaviour* belongs
  in that plugin's own repo. If it isn't clear which, ask rather than guess: a
  misfiled issue is one nobody finds again.
- **That board is shared across every Claude plugin repo**, not scoped to this
  one — `by-carlos/plan-staged-rollout` and `by-carlos/daikenja` file there too.
  So don't read the board as a view of this repo: filter by the Repository field
  before concluding anything about what is open here.
- **This repo is public.** An issue body is published the moment it is filed —
  and stays indexed even if edited or deleted afterwards.
- **Scrub before filing.** No hostnames, LAN IPs or subnets, CT/VM/container
  names, personal filesystem paths, email addresses, tokens, or raw log/console
  pastes. Redact to generic placeholders (`<router>`, `<nas>`, `10.x.x.x`,
  `/path/to/repo`) and keep the reproduction abstract enough to stand on its own.
- **Show the rendered body and get an explicit OK before filing — every time.**
  This gate is not waived by a general "capture these" from the maintainer;
  public is a one-way door.

## Validation & secret scanning

- [`scripts/validate_catalog.py`](scripts/validate_catalog.py) runs in CI on
  every PR and on pushes to `main`: the manifest parses and is well-formed, no entry uses a
  relative-path source, a `github` source or a non-`https://` url, every source
  resolves at its pinned ref, and README links resolve. Stdlib only. A url on a
  host other than `github.com` can't be resolved through the GitHub API and
  reports as a skip; a url that *is* on `github.com` but isn't a plain
  `<owner>/<repo>` URL is a hard error, not a skip. Source resolution only covers repos the
  run can see — a source in a repo the run cannot see reports as a **skip**, not
  a failure, so CI stays honest rather than red. **Every catalogued source is
  public today**, so nothing skips and every entry is genuinely resolved; a skip
  appearing in a run means something changed, not business as usual. A source
  that *is* visible but whose `ref` or manifest is missing is a hard error.
  `GH_TOKEN` resolves private sources locally.
- [gitleaks](https://github.com/gitleaks/gitleaks) runs in CI on every PR and on
  pushes to `main`, through the [shared action](#gitleaks-action); historical findings would be baselined in `.gitleaks-baseline.json`
  (currently empty). CI-only by design — no local pre-commit hook.
