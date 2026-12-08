# AVISTAnalyzer

Created with ACFS newproj wizard.

## PowerShell module

The `AVISTAnalyzer` module needs PowerShell 7.0 or later. It runs on Windows, Linux and macOS.

```
src/PowerShell/
├── AVISTAnalyzer/
│   ├── AVISTAnalyzer.psd1        # manifest: list each exported function in FunctionsToExport
│   ├── AVISTAnalyzer.psm1        # loader: dot-sources Private/ and Public/, exports Public/
│   ├── Public/                   # one exported function per file, named <Verb-Noun>.ps1
│   └── Private/                  # internal helpers, not exported
├── tests/                        # Pester 5+ tests (*.Tests.ps1)
├── PSScriptAnalyzerSettings.psd1
└── build.ps1                     # lint + test entry point
```

```powershell
Import-Module ./src/PowerShell/AVISTAnalyzer/AVISTAnalyzer.psd1
Get-AVISTAnalyzerInfo

pwsh ./src/PowerShell/build.ps1              # lint, then test
pwsh ./src/PowerShell/build.ps1 -Task Test   # tests only
pwsh ./src/PowerShell/build.ps1 -CI          # writes tests/TestResults.xml, exits non-zero on failure
```

To add a public function, create `Public/<Verb-Noun>.ps1` and add its name to `FunctionsToExport` in the manifest. A test fails if the manifest and `Public/` don't match.
