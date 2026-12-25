# Changelog

Notable changes to the catalog, newest first.

The catalog carries no versions, tags or releases — a plugin's version lives
in its own `plugin.json`, and merging here ships only the catalog and the shared
workflow. The `v*` tags version the shared `gitleaks` action. Entries are
therefore dated rather than numbered, and each date is the day the change
reached `main`. The format otherwise follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/).

## 2026-12-25

### Added

- A shared `gitleaks` action that other repositories call at a pinned commit. It
  runs one fixed version of the scanner image instead of the newest one, and
  Dependabot proposes new versions. It has its own `v*` tags. The plugin list is
  unchanged.
- A check on `main` that fails while a change to that action has no tag, and prints
  the commands that tag it.

### Changed

- This repository scans with that action, pins the other actions it uses to a
  commit, and scans once per pull request commit instead of twice.
- The shared `parent-status` workflow runs on a private caller's own runner when
  that repository sets the `CI_RUNNER` variable. Without it, a private caller
  skips the timed run. Public callers stay on GitHub's runners. The recommended
  timed run is now at 00:00 and 12:00 UTC.
- The shared `parent-status` workflow closes a parent issue when its last
  sub-issue closes, unless the parent has an AI prompt, has the `needs:user`
  label or was reopened after an automatic close; those get a comment, as
  before. A caller that adds the daily trigger also covers sub-issues in other
  repositories.

## 2026-12-05

### Added

- A shared `parent-status` workflow that other repositories call to keep a
  parent issue's status in step with its sub-issues. The plugin list is
  unchanged.
- This repository calls that workflow for its own issues.

## 2026-12-03

### Added

- `tensei`, the Daikenja way of working as an output style that switches itself
  on while the plugin is enabled. It moved out of `daikenja` into its own
  repository; the entry points at that repository's `release` branch.

## 2026-08-24

### Fixed

- Plugin installs failed on any machine without SSH configured for GitHub, with
  `Host key verification failed`. Both entries used a `github` owner/repo
  source, which Claude Code clones over SSH by default. They now use a `url`
  source with the full `https://` URL, so installs need no SSH key, no
  `known_hosts` entry and no environment variable. Adding the marketplace was
  never affected, which is why this looked like a broken plugin.

### Changed

- `scripts/validate_catalog.py` now rejects `github` sources and any url that
  isn't `https://`, so the SSH-only form can't come back.
- The README now tells users to add the marketplace by its full `https://` URL
  instead of the `by-carlos/claude-plugins` shorthand. Both work — the
  marketplace path falls back to HTTPS when SSH isn't set up — but the shorthand
  is recorded as a GitHub source, so the transport is re-decided by an SSH probe
  on every refresh. The full URL is fetched the same way on every machine.
- This changelog is dated rather than versioned, matching a repository that has
  no versions to number.

## 2026-08-15

### Added

- `daikenja` plugin entry. Not an assistant — a sage you consult in the shape
  of a Claude Code plugin. It knows your work, the work around you, and where
  to go next. In private beta at the time it was listed.

## 2026-07-08

### Added

- `plan-staged-rollout` plugin entry. Claude Code plugin — run big projects as
  many small, resumable sessions instead of one huge one.
