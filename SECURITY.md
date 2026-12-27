# Security policy

## Report a vulnerability

[Report a vulnerability privately on GitHub](https://github.com/lkhorasandzhian/powershell-cli-tools/security/advisories/new).
Use this channel for the PowerShell module, the installer, release archives and GitHub Actions workflows.
Keep sensitive details out of public issues, discussions and pull requests.

Please include the following details when available.

- The release tag or commit and how you installed the tools.
- Your Windows and PowerShell versions.
- The affected command, installer step or workflow and the permissions needed to reproduce the issue.
- Minimal steps to reproduce it with sample data, the expected result and the security impact.

Remove credentials, personal paths and private data from logs and screenshots.
If the issue involves the installer, share only the relevant lines of a sample PowerShell profile.

Use the private report to discuss a fix and coordinate disclosure with the maintainer.

## Workflow dependencies

Actions from `actions`, `github` and `microsoft` can use release tags.
For other publishers, verify the release in the upstream repository and pin the action or reusable workflow to its full 40-character commit SHA.
Keep the release tag in a comment next to the SHA for review.
