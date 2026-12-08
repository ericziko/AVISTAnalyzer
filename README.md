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

### Commands

| Command | Purpose |
|---------|---------|
| `Get-AVISTAnalyzerInfo` | Module name, version, path and runtime, for diagnostics. |
| `Get-AVISTPopulatedKey` | Unique keys in a JSON records array that have a value in at least one record. |

```powershell
# Keys worth extracting: skips keys that are missing, null, "", whitespace, [] or {} in every record
(Get-AVISTPopulatedKey -Path ./export.json) -join ','               # FirstName,LastName,Position
Get-AVISTPopulatedKey -Path ./export.json -PropertyPath 'data.items' # records somewhere other than .records
Get-ChildItem ./exports/*.json | Get-AVISTPopulatedKey               # union across many files
```

`Get-AVISTPopulatedKey` loads each file into memory once with System.Text.Json. A 127 MB file with 300,000 records takes about 4 seconds and about 530 MB of memory.

To add a public function, create `Public/<Verb-Noun>.ps1` and add its name to `FunctionsToExport` in the manifest. A test fails if the manifest and `Public/` don't match.
