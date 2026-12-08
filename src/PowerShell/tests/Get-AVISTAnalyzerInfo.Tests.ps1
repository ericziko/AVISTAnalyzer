BeforeAll {
    Import-Module -Name (Join-Path -Path $PSScriptRoot -ChildPath '../AVISTAnalyzer/AVISTAnalyzer.psd1') -Force
}

AfterAll {
    Remove-Module AVISTAnalyzer -Force -ErrorAction SilentlyContinue
}

Describe 'Get-AVISTAnalyzerInfo' {
    BeforeAll {
        $script:info = Get-AVISTAnalyzerInfo
    }

    It 'reports the module name' {
        $info.Name | Should -Be 'AVISTAnalyzer'
    }

    It 'reports the manifest version' {
        $info.Version | Should -Be (Get-Module AVISTAnalyzer).Version
    }

    It 'reports the module path' {
        $info.Path | Should -Exist
    }

    It 'reports a known platform' {
        $info.Platform | Should -BeIn @('Windows', 'Linux', 'MacOS')
    }

    It 'carries the AVISTAnalyzer.Info type name' {
        $info.PSObject.TypeNames | Should -Contain 'AVISTAnalyzer.Info'
    }
}

Describe 'Get-AVISTPlatform (private)' {
    It 'matches the automatic platform variables' {
        InModuleScope AVISTAnalyzer {
            $expected = if ($IsWindows) { 'Windows' } elseif ($IsLinux) { 'Linux' } elseif ($IsMacOS) { 'MacOS' } else { 'Unknown' }
            Get-AVISTPlatform | Should -Be $expected
        }
    }
}
