# Repository instructions

- Keep runtime code in Bash and standard Linux tools. Use English for
  source comments, diagnostics and public documentation.
- Read [the architecture](docs/architecture.md) before changing settings.
  Keep profile data separate from hardware detection. Preserve existing
  input sources, unrelated options and the first backup.
- Never evaluate device, environment or snapshot data as code. Keep sudo
  scoped to specific system operations. Never pair or trust devices
  automatically.
- Run `./tests/check.sh` as a regular user. Add failure cases and fixture
  coverage for changes. Never use real settings, sudo, Bluetooth devices
  or kernel writes for development tests.
- Remove identifiers from examples, fixtures, logs and commit metadata.
  Review the staged diff and run the privacy scan before committing.
- Use feature branches and Conventional Commits. Update the unreleased
  changelog and relevant docs. Keep hardware claims tied to evidence.
- Publishing, pushing and tagging require explicit maintainer approval.
