# Contributing

Start with the [architecture](docs/architecture.md) and
[testing guide](docs/testing.md). Small, independently reviewable changes
are welcome. Use English in code, comments, documentation and reports.

## Local workflow

1. Branch from stable `main` using a descriptive name such as
   `feat/add-layout-fixture` or `fix/restore-drift`.
2. Add a synthetic regression case before changing behavior. Never test
   the installer against a developer workstation. Hardware testing is a
   separate, opt-in activity on a dedicated machine.
3. Run `./tests/check.sh`. Update the docs and the appropriate section of
   `CHANGELOG.md` under Unreleased.
4. Stage individual paths. Review `git diff --cached` and
   `git diff --cached --check`. Check the author and committer identities
   locally. Use privacy-safe attribution and remove identifying data.
5. Use [Conventional Commits](https://www.conventionalcommits.org/), for
   example `fix: preserve input sources on restore`. Explain the reason
   for non-obvious changes in the body.
6. In the pull request, summarize the problem, tests, rollback path and
   remaining hardware uncertainty. Request review before merging.

## Keyboard profiles

Follow the [hardware reporting guide](docs/hardware-compatibility.md).
Separate transport IDs, physical geometry and printed language. Include
tests for generic fallback, ambiguous detection, repeated setup and
restore. Maintain support for decoding backups from previous versions.

## Recommended branch protection

Once a shared repository exists, protect `main`. Require a pull request,
one approving review, resolution of conversations and the passing
`validate` job from CI. Dismiss stale approvals after changes. Block
force pushes and branch deletion. Prefer squash merging with a
Conventional Commit title and keep the branch up to date before merge.
These are recommendations for maintainers. No repository settings are
changed by this project.

## Versioning

Follow [Semantic Versioning](https://semver.org/) and
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/). Keep work under
Unreleased until a maintainer approves a release. At release time, align
the CLI version, dated changelog section and approved version tag.
