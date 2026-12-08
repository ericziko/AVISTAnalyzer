function Resolve-AVISTJsonArray {
    <#
    .SYNOPSIS
        Returns the JSON array at a dot-separated property path, or the root if it is an array.

    .DESCRIPTION
        If Root is an array it is returned as-is and PropertyPath is ignored. Otherwise
        each segment of PropertyPath is looked up in turn (case-sensitive), and the
        element at the end must be an array. Otherwise throws an error that names the
        failing segment; the caller adds the file name.
    #>
    [CmdletBinding()]
    [OutputType([System.Text.Json.JsonElement])]
    param(
        [Parameter(Mandatory)]
        [System.Text.Json.JsonElement]$Root,

        [Parameter(Mandatory)]
        [AllowEmptyString()]
        [string]$PropertyPath
    )

    $arrayKind = [System.Text.Json.JsonValueKind]::Array
    $objectKind = [System.Text.Json.JsonValueKind]::Object

    if ($Root.ValueKind -eq $arrayKind) {
        return $Root
    }

    $current = $Root
    $walked = @()
    foreach ($segment in ($PropertyPath -split '\.' | Where-Object { $_ -ne '' })) {
        $walked += $segment
        $next = [System.Text.Json.JsonElement]::new()
        if ($current.ValueKind -ne $objectKind -or -not $current.TryGetProperty($segment, [ref]$next)) {
            throw "Property path '$($walked -join '.')' was not found."
        }
        $current = $next
    }

    if ($current.ValueKind -ne $arrayKind) {
        $shown = if ($PropertyPath) { "'$PropertyPath'" } else { 'The document root' }
        throw "$shown is a JSON $($current.ValueKind), not an array."
    }

    $current
}
