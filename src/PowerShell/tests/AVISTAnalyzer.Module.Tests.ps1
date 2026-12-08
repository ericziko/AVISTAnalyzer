BeforeAll {
    $script:moduleRoot = Join-Path -Path $PSScriptRoot -ChildPath '../AVISTAnalyzer'
    $script:manifestPath = Join-Path -Path $moduleRoot -ChildPath 'AVISTAnalyzer.psd1'
    Import-Module -Name $manifestPath -Force
}

AfterAll {
    Remove-Module AVISTAnalyzer -Force -ErrorAction SilentlyContinue
}

Describe 'AVISTAnalyzer module manifest' {
    It 'is a valid manifest' {
        { Test-ModuleManifest -Path $manifestPath -ErrorAction Stop } | Should -Not -Throw
    }

    It 'targets PowerShell Core 7+' {
        $manifest = Test-ModuleManifest -Path $manifestPath
        $manifest.PowerShellVersion | Should -BeGreaterOrEqual ([version]'7.0')
        $manifest.CompatiblePSEditions | Should -Be @('Core')
    }

    It 'exports exactly the functions in Public/' {
        $publicNames = @(Get-ChildItem (Join-Path $moduleRoot 'Public') -Filter '*.ps1' -File).BaseName | Sort-Object
        $manifestNames = @((Test-ModuleManifest -Path $manifestPath).ExportedFunctions.Keys) | Sort-Object
        $loadedNames = @((Get-Module AVISTAnalyzer).ExportedFunctions.Keys) | Sort-Object

        $manifestNames | Should -Be $publicNames
        $loadedNames | Should -Be $publicNames
    }

    It 'does not export private functions' {
        Get-Command -Module AVISTAnalyzer -Name 'Get-AVISTPlatform' -ErrorAction SilentlyContinue |
            Should -BeNullOrEmpty
    }
}

BeforeDiscovery {
    $script:publicFunctions = @(
        Get-ChildItem -Path (Join-Path -Path $PSScriptRoot -ChildPath '../AVISTAnalyzer/Public') -Filter '*.ps1' -File
    ).BaseName
}

Describe 'Public function help' {
    It '<_> has a synopsis and an example' -ForEach $publicFunctions {
        $help = Get-Help $_ -Full
        $help.Synopsis | Should -Not -BeNullOrEmpty
        $help.Synopsis | Should -Not -BeLike "$_*"   # auto-generated help starts with the syntax line
        @($help.Examples.Example).Count | Should -BeGreaterThan 0
    }
}
