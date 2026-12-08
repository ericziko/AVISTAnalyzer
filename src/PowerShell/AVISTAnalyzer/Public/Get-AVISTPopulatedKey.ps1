function Get-AVISTPopulatedKey {
    <#
    .SYNOPSIS
        Lists the unique keys in an array of JSON records that hold a value in at least one record.

    .DESCRIPTION
        Reads one or more JSON files, finds the array of records in each one, and returns
        every key that has a real value in at least one record. Use the result to decide
        which fields are worth extracting from a large dataset.

        A key is skipped when, in every record, it is one of the following:
          - missing
          - null
          - an empty or whitespace-only string
          - an empty array ([]) or empty object ({})

        Numbers (including 0) and booleans (including false) count as values.

        Keys are returned as strings in the order they first appear in the data.
        Key comparison is case-sensitive, as in JSON. When several files are given,
        the result is the union across all of them.

        Each file is loaded into memory once with System.Text.Json, which suits files
        up to a few hundred megabytes.

    .PARAMETER Path
        Path to one or more JSON files. Wildcards are supported. Accepts pipeline input,
        including FileInfo objects from Get-ChildItem.

    .PARAMETER PropertyPath
        Dot-separated path from the document root to the records array, for example
        'records' or 'data.items'. Defaults to 'records'. Ignored when the document root
        is itself an array.

    .EXAMPLE
        Get-AVISTPopulatedKey -Path ./export.json

        FirstName
        LastName
        Position

        Returns each key from the top-level 'records' array that has a value somewhere.

    .EXAMPLE
        (Get-AVISTPopulatedKey -Path ./export.json) -join ','

        FirstName,LastName,Position

    .EXAMPLE
        Get-ChildItem ./exports/*.json | Get-AVISTPopulatedKey -PropertyPath 'data.items'

        Returns the combined list of populated keys across every file, reading the
        records from data.items in each one.

    .OUTPUTS
        System.String
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory, Position = 0, ValueFromPipeline, ValueFromPipelineByPropertyName)]
        [Alias('FullName')]
        [ValidateNotNullOrEmpty()]
        [string[]]$Path,

        [ValidateNotNull()]
        [string]$PropertyPath = 'records'
    )

    begin {
        # Every key seen in any record, in first-seen order, and the subset that has a value.
        $seenOrder = [System.Collections.Generic.List[string]]::new()
        $seen = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal)
        $populated = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal)

        $documentOptions = [System.Text.Json.JsonDocumentOptions]::new()
        $documentOptions.AllowTrailingCommas = $true
        $documentOptions.CommentHandling = [System.Text.Json.JsonCommentHandling]::Skip

        $kindNull = [System.Text.Json.JsonValueKind]::Null
        $kindString = [System.Text.Json.JsonValueKind]::String
        $kindArray = [System.Text.Json.JsonValueKind]::Array
        $kindObject = [System.Text.Json.JsonValueKind]::Object
    }

    process {
        foreach ($item in $Path) {
            try {
                $resolvedPaths = @(Resolve-Path -Path $item -ErrorAction Stop |
                        Where-Object { $_.Provider.Name -eq 'FileSystem' } |
                        ForEach-Object ProviderPath)
            } catch {
                $PSCmdlet.WriteError($_)
                continue
            }

            foreach ($file in $resolvedPaths) {
                $document = $null
                try {
                    $stream = [System.IO.File]::OpenRead($file)
                    try {
                        $document = [System.Text.Json.JsonDocument]::Parse($stream, $documentOptions)
                    } finally {
                        $stream.Dispose()
                    }

                    $records = Resolve-AVISTJsonArray -Root $document.RootElement -PropertyPath $PropertyPath
                    $skipped = 0

                    foreach ($record in $records.EnumerateArray()) {
                        if ($record.ValueKind -ne $kindObject) {
                            $skipped++
                            continue
                        }

                        foreach ($property in $record.EnumerateObject()) {
                            $name = $property.Name
                            if ($seen.Add($name)) {
                                $seenOrder.Add($name)
                            }
                            if ($populated.Contains($name)) {
                                continue
                            }

                            # Inlined rather than a helper call: this loop runs once per field per record.
                            $value = $property.Value
                            $hasValue = switch ($value.ValueKind) {
                                $kindNull { $false; break }
                                $kindString { -not [string]::IsNullOrWhiteSpace($value.GetString()); break }
                                $kindArray { $value.GetArrayLength() -gt 0; break }
                                $kindObject { $value.EnumerateObject().MoveNext(); break }
                                default { $true }
                            }
                            if ($hasValue) {
                                [void]$populated.Add($name)
                            }
                        }
                    }

                    if ($skipped -gt 0) {
                        Write-Warning "${file}: skipped $skipped record(s) that are not JSON objects."
                    }
                } catch {
                    # Unwrap "Exception calling 'Parse' with '2' argument(s)" to show the JSON error itself.
                    $exception = $_.Exception
                    if ($exception -is [System.Management.Automation.MethodInvocationException] -and $exception.InnerException) {
                        $exception = $exception.InnerException
                    }
                    $record = [System.Management.Automation.ErrorRecord]::new(
                        $exception,
                        'AVISTPopulatedKey.FileFailed',
                        [System.Management.Automation.ErrorCategory]::InvalidData,
                        $file)
                    $record.ErrorDetails = [System.Management.Automation.ErrorDetails]::new("${file}: $($exception.Message)")
                    $PSCmdlet.WriteError($record)
                } finally {
                    if ($null -ne $document) {
                        $document.Dispose()
                    }
                }
            }
        }
    }

    end {
        foreach ($name in $seenOrder) {
            if ($populated.Contains($name)) {
                $name
            }
        }
    }
}
