#Requires -Version 7.0
<#
.SYNOPSIS
    Lints and tests the AVISTAnalyzer module.

.PARAMETER Task
    Analyze - run PSScriptAnalyzer over the module and tests.
    Test    - run the Pester test suite.
    All     - Analyze, then Test (default).

.PARAMETER CI
    Write NUnit test results to tests/TestResults.xml and exit non-zero on failure.

.EXAMPLE
    pwsh ./src/PowerShell/build.ps1
    pwsh ./src/PowerShell/build.ps1 -Task Test
#>
[CmdletBinding()]
param(
    [ValidateSet('Analyze', 'Test', 'All')]
    [string]$Task = 'All',

    [switch]$CI
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$moduleRoot = Join-Path $PSScriptRoot 'AVISTAnalyzer'
$testsRoot = Join-Path $PSScriptRoot 'tests'
$settingsPath = Join-Path $PSScriptRoot 'PSScriptAnalyzerSettings.psd1'

function Invoke-Analyze {
    Import-Module PSScriptAnalyzer -ErrorAction Stop
    $findings = @(
        foreach ($path in @($moduleRoot, $testsRoot, $PSCommandPath)) {
            Invoke-ScriptAnalyzer -Path $path -Recurse -Settings $settingsPath
        }
    )
    if ($findings.Count -gt 0) {
        $report = $findings | Format-Table -AutoSize -Wrap RuleName, Severity, ScriptName, Line, Message | Out-String
        throw "PSScriptAnalyzer reported $($findings.Count) finding(s):`n$report"
    }
    Write-Information 'PSScriptAnalyzer: no findings.' -InformationAction Continue
}

function Invoke-Test {
    param([bool]$IsCI)

    Import-Module Pester -MinimumVersion 5.5.0 -ErrorAction Stop
    $config = New-PesterConfiguration
    $config.Run.Path = $testsRoot
    $config.Run.Exit = $IsCI
    $config.Output.Verbosity = 'Detailed'
    if ($IsCI) {
        $config.TestResult.Enabled = $true
        $config.TestResult.OutputPath = Join-Path $testsRoot 'TestResults.xml'
    }
    Invoke-Pester -Configuration $config
}

if ($Task -in 'Analyze', 'All') { Invoke-Analyze }
if ($Task -in 'Test', 'All') { Invoke-Test -IsCI $CI.IsPresent }
