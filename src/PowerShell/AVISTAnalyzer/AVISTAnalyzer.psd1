@{
    RootModule           = 'AVISTAnalyzer.psm1'
    ModuleVersion        = '0.1.0'
    GUID                 = '6e6fe28f-52a3-49d8-90a7-6949b27d4cdc'
    Author               = 'Eric Ziko'
    CompanyName          = 'Unknown'
    Copyright            = '(c) Eric Ziko. All rights reserved.'
    Description          = 'AVISTAnalyzer PowerShell module.'
    PowerShellVersion    = '7.0'
    CompatiblePSEditions = @('Core')

    # Keep in sync with the files in Public/. A Pester test enforces this.
    FunctionsToExport    = @(
        'Get-AVISTAnalyzerInfo'
        'Get-AVISTPopulatedKey'
    )
    CmdletsToExport      = @()
    VariablesToExport    = @()
    AliasesToExport      = @()

    PrivateData          = @{
        PSData = @{
            Tags = @('AVIST', 'Analyzer', 'PSEdition_Core', 'Windows', 'Linux', 'MacOS')
        }
    }
}
