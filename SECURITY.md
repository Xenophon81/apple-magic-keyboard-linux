# Security policy

The 0.1.0 milestone is under development. Report issues against the latest
source and include the affected version or commit.

## Private reporting

If the repository offers **Security → Report a vulnerability**, use that
private channel. Otherwise contact a maintainer through a verified private
channel. If none is listed, request a private contact method without
describing the vulnerability publicly. Do not include exploit details in
a public issue or pull request.

Describe the affected action, the observed impact, the environment and
the smallest safe reproduction using synthetic inputs. Omit Bluetooth
addresses, serial numbers, pairing codes, usernames, home paths, hostnames,
raw device output and backups.

## Trust boundaries

- Run a reviewed checkout from a regular desktop account with trusted
  system tools. Never grant passwordless sudo permissions to the CLI.
- Protect your private state directory and backups. Access to the same
  account allows a person to change that account's data.
- GNOME changes belong to one user. Driver changes affect all compatible
  keyboards and users. Coordinate with the system administrator.
- A device name is only a hint. Verify every pairing yourself. The CLI
  uses read-only BlueZ queries and does not change pairing or trust.
- If a backup or driver file looks unfamiliar, stop and inspect it
  privately. Do not bypass the ownership or content checks.
