# powershell-cli-tools

Collection of useful PowerShell 7 scripts, shortcuts and CLI tools for productivity and terminal enhancements.

<img width="640" height="320" alt="powershell-cli-tools_preview" src="https://github.com/user-attachments/assets/28c17a66-cc06-4a3b-af72-4091966fdfe6" />

[![GitHub stars](https://img.shields.io/github/stars/lkhorasandzhian/powershell-cli-tools?style=social)](https://github.com/lkhorasandzhian/powershell-cli-tools/stargazers)

## Features

- `Get-FileCount` for file counters by extension
- `Get-LineCount` for line counters by extension
- `Get-CodeStats` for combined file and line summaries
- `Show-ColorTree` for colorful directory tree output
- Handy legacy aliases like `file-counter`, `tree-color`, `la`, `..`, `home`, and `repos`

## Project Structure

```text
PowerShellCliTools/
├── PowerShellCliTools.psd1
├── PowerShellCliTools.psm1
├── Public/
└── Private/
```

Public commands live in `Public`, while shared helpers stay in `Private`. This keeps the module easier to extend without growing one large script file.

## Requirements

- Windows
- PowerShell 7.2 or later (`pwsh`)

## Quick start

```powershell
git clone https://github.com/lkhorasandzhian/powershell-cli-tools
cd powershell-cli-tools
.\install.ps1
```

The installer copies the module to your PowerShell modules directory and adds an `Import-Module` line to your PowerShell profile.

### 🚀 Install

Review the source, module destination, and profile paths shown by the installer, then enter `y` or `yes` to continue. Before updating an existing profile, the installer creates a dated backup and preserves any existing `$PROFILE.bak`.

For unattended installation, run `.\install.ps1 -Yes` to skip the prompt.

### 🛠 Development

You can import the local module directly while working on it:

```powershell
Import-Module .\PowerShellCliTools\PowerShellCliTools.psd1 -Force
Get-Command -Module PowerShellCliTools
```

The module exports PowerShell-style command names and keeps the old shorter names as aliases for convenience.

If you find this useful, consider giving it a star ❤️ — it really helps the project grow and keeps me motivated to add more tools!
More tools and improvements are coming.

## 📁 Repository structure

```txt
powershell-cli-tools/
├── .github/
│   ├── cover/
│   │   └── powershell-cli-tools_preview.png
│   ├── psscriptanalyzer/
│   │   ├── Application.psd1
│   │   └── Development.psd1
│   ├── releases/
│   │   └── v2.0.1.md
│   ├── scripts/
│   │   ├── tests/
│   │   ├── Export-AnalysisSarif.ps1
│   │   ├── Invoke-CodeAnalysis.ps1
│   │   └── New-ReleasePackage.ps1
│   ├── workflows/
│   │   ├── action-pins.yml
│   │   ├── manual-tests.yml
│   │   ├── psscriptanalyzer.yml
│   │   └── release.yml
│   ├── dependabot.yml
│   └── self-approval.yml
├── PowerShellCliTools/
│   ├── Private/
│   │   ├── Get-ExtensionColor.ps1
│   │   ├── Get-ProjectFiles.ps1
│   │   ├── Show-TreeNode.ps1
│   │   └── Write-ColoredFile.ps1
│   ├── Public/
│   │   ├── Get-CodeStats.ps1
│   │   ├── Get-FileCount.ps1
│   │   ├── Get-LineCount.ps1
│   │   └── Show-ColorTree.ps1
│   ├── PowerShellCliTools.psd1
│   └── PowerShellCliTools.psm1
├── test/
│   └── 01/
│       ├── tree-color-test/
│       └── create-tree-test.ps1
├── tests/
│   └── PowerShellCliTools.Tests.ps1
├── .gitattributes
├── install.ps1
├── LICENSE
├── README.md
└── SECURITY.md
```

## 🧪 Tests

Test cases are located in the `tests/` directory.
They are used to verify that the module imports correctly and that the expected commands and aliases are available.

```powershell
Invoke-Pester .\tests
```

## Security

See the [security policy](https://github.com/lkhorasandzhian/powershell-cli-tools/security/policy) to report a vulnerability privately or review the rules for GitHub Actions dependencies.

## Releases

The [Release workflow](.github/workflows/release.yml) checks that the tag matches `ModuleVersion` and runs the Application profile on the selected source before Pester and packaging. It packages the module, installer, README and license in ZIP and RAR archives. It uses [rarfast](https://github.com/nzbfast/rarfast) for RAR and checks every file after extracting both archives with 7-Zip.

### Publish a new version

1. Update `ModuleVersion` in `PowerShellCliTools/PowerShellCliTools.psd1` and write the release description in `.github/releases/v<version>.md`. For example, version `2.0.2` uses `.github/releases/v2.0.2.md`.
2. Merge both changes into `main`. Pull requests that change the notes or release tooling preview the package without publishing.
3. Tag the merged commit and push the tag. **Pushing the tag automatically publishes the release** once verification succeeds.

```bash
git switch main
git pull --ff-only origin main
git tag -a v2.0.2 -m "Release v2.0.2"
git push origin v2.0.2
```

### Build an existing tag

In **Actions → Release → Run workflow**, select `main` and enter an existing tag such as `v2.0.1`. The workflow takes the code and tests from the tag and the release notes and tools from the selected workflow revision. This also works for tags created before the workflow existed.

Leave **Publish as the latest GitHub release** unchecked to download the `release` artifact for inspection. Check it to publish. The workflow copies the Markdown into the release description, verifies both uploads in a draft and marks the release as **Latest**. It stops if a draft or published release already exists for the tag. If an upload failed, inspect the draft before retrying.
