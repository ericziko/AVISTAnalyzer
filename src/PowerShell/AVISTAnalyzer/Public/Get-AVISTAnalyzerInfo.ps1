function Get-AVISTAnalyzerInfo {
    <#
    .SYNOPSIS
        Returns information about the loaded AVISTAnalyzer module.

    .DESCRIPTION
        Reports the module name, version, install path, and the PowerShell
        runtime it is running under. Useful for diagnostics and bug reports.

    .EXAMPLE
        Get-AVISTAnalyzerInfo

        Name             : AVISTAnalyzer
        Version          : 0.1.0
        ...
    #>
    [CmdletBinding()]
    [OutputType([pscustomobject])]
    param()

    $module = $MyInvocation.MyCommand.Module

    [pscustomobject]@{
        PSTypeName        = 'AVISTAnalyzer.Info'
        Name              = $module.Name
        Version           = $module.Version
        Path              = $module.ModuleBase
        PowerShellVersion = $PSVersionTable.PSVersion
        Platform          = Get-AVISTPlatform
    }
}
