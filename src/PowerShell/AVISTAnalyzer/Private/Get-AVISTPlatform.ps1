function Get-AVISTPlatform {
    <#
    .SYNOPSIS
        Returns the current OS platform as 'Windows', 'Linux', 'MacOS' or 'Unknown'.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param()

    if ($IsWindows) { return 'Windows' }
    if ($IsLinux) { return 'Linux' }
    if ($IsMacOS) { return 'MacOS' }
    'Unknown'
}
