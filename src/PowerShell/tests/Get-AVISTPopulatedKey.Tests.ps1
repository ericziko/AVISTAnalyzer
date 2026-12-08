BeforeAll {
    Import-Module -Name (Join-Path -Path $PSScriptRoot -ChildPath '../AVISTAnalyzer/AVISTAnalyzer.psd1') -Force

    function Write-JsonFixture {
        param([string]$Name, [string]$Content)
        $file = Join-Path -Path $TestDrive -ChildPath $Name
        Set-Content -LiteralPath $file -Value $Content -Encoding utf8NoBOM
        $file
    }

    # Runs the command and splits what it emits into output and error records. This counts
    # only errors that reach the error stream; -ErrorVariable would also collect exceptions
    # the function caught internally.
    function Invoke-Captured {
        param([scriptblock]$ScriptBlock)
        $all = @(& $ScriptBlock 2>&1)
        [pscustomobject]@{
            Output = @($all | Where-Object { $_ -isnot [System.Management.Automation.ErrorRecord] })
            Errors = @($all | Where-Object { $_ -is [System.Management.Automation.ErrorRecord] })
        }
    }
}

AfterAll {
    Remove-Module AVISTAnalyzer -Force -ErrorAction SilentlyContinue
}

Describe 'Get-AVISTPopulatedKey' {
    Context 'the sample from the request' {
        BeforeAll {
            $script:sample = Write-JsonFixture -Name 'sample.json' -Content @'
{
  "records": [
    { "FirstName": "Joe",  "LastName": "Blow", "Position": "Manager", "Salary": "" },
    { "FirstName": "Fred", "LastName": "",     "Position": "Manager", "Salary": "" }
  ]
}
'@
        }

        It 'returns FirstName, LastName, Position in order and drops Salary' {
            $result = @(Get-AVISTPopulatedKey -Path $sample)
            $result | Should -Be @('FirstName', 'LastName', 'Position')
            ($result -join ',') | Should -BeExactly 'FirstName,LastName,Position'
        }

        It 'returns strings' {
            Get-AVISTPopulatedKey -Path $sample | ForEach-Object { $_ | Should -BeOfType [string] }
        }
    }

    Context 'what counts as a value' {
        BeforeAll {
            $script:kinds = Write-JsonFixture -Name 'kinds.json' -Content @'
{
  "records": [
    {
      "Null": null, "Empty": "", "Spaces": "  \t ", "EmptyArray": [], "EmptyObject": {},
      "Zero": 0, "False": false, "Text": "x", "List": [""], "Nested": { "a": "" }
    }
  ]
}
'@
        }

        It 'skips null, empty or whitespace strings, [] and {}' {
            $result = Get-AVISTPopulatedKey -Path $kinds
            foreach ($empty in 'Null', 'Empty', 'Spaces', 'EmptyArray', 'EmptyObject') {
                $result | Should -Not -Contain $empty
            }
        }

        It 'keeps 0, false, text and non-empty arrays or objects' {
            Get-AVISTPopulatedKey -Path $kinds | Should -Be @('Zero', 'False', 'Text', 'List', 'Nested')
        }
    }

    Context 'keys across records' {
        It 'includes a key that has a value in only one record and is missing from others' {
            $file = Write-JsonFixture -Name 'sparse.json' -Content @'
{ "records": [ { "A": "" }, { "B": "" }, { "C": 1 }, { "A": "late" } ] }
'@
            Get-AVISTPopulatedKey -Path $file | Should -Be @('A', 'C')
        }

        It 'returns each key once' {
            $file = Write-JsonFixture -Name 'dupes.json' -Content '{ "records": [ { "A": 1 }, { "A": 2 }, { "A": 3 } ] }'
            @(Get-AVISTPopulatedKey -Path $file) | Should -Be @('A')
        }

        It 'treats keys as case-sensitive' {
            $file = Write-JsonFixture -Name 'case.json' -Content '{ "records": [ { "name": "x" }, { "Name": "" } ] }'
            @(Get-AVISTPopulatedKey -Path $file) | Should -Be @('name')
        }

        It 'returns nothing for an empty records array' {
            $file = Write-JsonFixture -Name 'none.json' -Content '{ "records": [] }'
            Get-AVISTPopulatedKey -Path $file | Should -BeNullOrEmpty
        }

        It 'warns about and skips records that are not objects' {
            $file = Write-JsonFixture -Name 'mixed.json' -Content '{ "records": [ 1, "x", null, { "A": 1 } ] }'
            $result = Get-AVISTPopulatedKey -Path $file -WarningVariable warnings -WarningAction SilentlyContinue
            $result | Should -Be @('A')
            $warnings | Should -HaveCount 1
            "$warnings" | Should -BeLike '*skipped 3 record(s)*'
        }
    }

    Context 'finding the records array' {
        It 'follows a dotted -PropertyPath' {
            $file = Write-JsonFixture -Name 'nested.json' -Content '{ "data": { "items": [ { "X": 1, "Y": "" } ] } }'
            Get-AVISTPopulatedKey -Path $file -PropertyPath 'data.items' | Should -Be @('X')
        }

        It 'uses the root when the document is an array' {
            $file = Write-JsonFixture -Name 'root.json' -Content '[ { "X": "" , "Y": true } ]'
            Get-AVISTPopulatedKey -Path $file | Should -Be @('Y')
        }

        It 'writes one error naming the file and path when the property is missing' {
            $file = Write-JsonFixture -Name 'missing.json' -Content '{ "rows": [] }'
            $run = Invoke-Captured { Get-AVISTPopulatedKey -Path $file -ErrorAction Continue }
            $run.Output | Should -BeNullOrEmpty
            $run.Errors | Should -HaveCount 1
            "$($run.Errors[0])" | Should -BeExactly "${file}: Property path 'records' was not found."
            $run.Errors[0].FullyQualifiedErrorId | Should -BeLike 'AVISTPopulatedKey.FileFailed*'
        }

        It 'writes an error when the path is not an array' {
            $file = Write-JsonFixture -Name 'notarray.json' -Content '{ "records": { "A": 1 } }'
            $run = Invoke-Captured { Get-AVISTPopulatedKey -Path $file -ErrorAction Continue }
            $run.Errors | Should -HaveCount 1
            "$($run.Errors[0])" | Should -BeExactly "${file}: 'records' is a JSON Object, not an array."
        }

        It 'writes one readable error for invalid JSON' {
            $file = Write-JsonFixture -Name 'bad.json' -Content '{ "records": [ { "A": 1 } '
            $run = Invoke-Captured { Get-AVISTPopulatedKey -Path $file -ErrorAction Continue }
            $run.Errors | Should -HaveCount 1
            "$($run.Errors[0])" | Should -BeLike "${file}: *"
            "$($run.Errors[0])" | Should -Not -BeLike '*Exception calling*'
            $run.Errors[0].Exception | Should -BeOfType [System.Text.Json.JsonException]
        }

        It 'stops on errors when -ErrorAction Stop is used' {
            $file = Write-JsonFixture -Name 'stop.json' -Content '{ "rows": [] }'
            { Get-AVISTPopulatedKey -Path $file -ErrorAction Stop } | Should -Throw "*was not found*"
        }

        It 'accepts trailing commas and comments' {
            $file = Write-JsonFixture -Name 'lenient.json' -Content @'
{
  // export from system X
  "records": [ { "A": 1, }, ],
}
'@
            Get-AVISTPopulatedKey -Path $file | Should -Be @('A')
        }
    }

    Context 'multiple files' {
        BeforeAll {
            $script:dir = Join-Path -Path $TestDrive -ChildPath 'multi'
            New-Item -ItemType Directory -Path $dir | Out-Null
            Set-Content -LiteralPath (Join-Path -Path $dir -ChildPath 'a.json') -Value '{ "records": [ { "A": 1, "B": "" } ] }'
            Set-Content -LiteralPath (Join-Path -Path $dir -ChildPath 'b.json') -Value '{ "records": [ { "B": 2, "C": "" } ] }'
        }

        It 'combines keys across files given by wildcard' {
            Get-AVISTPopulatedKey -Path (Join-Path -Path $dir -ChildPath '*.json') | Should -Be @('A', 'B')
        }

        It 'accepts files from Get-ChildItem on the pipeline' {
            Get-ChildItem -Path $dir -Filter '*.json' | Get-AVISTPopulatedKey | Should -Be @('A', 'B')
        }

        It 'keeps going after a file that does not exist' {
            $paths = @((Join-Path -Path $dir -ChildPath 'nope.json'), (Join-Path -Path $dir -ChildPath 'a.json'))
            $run = Invoke-Captured { Get-AVISTPopulatedKey -Path $paths -ErrorAction Continue }
            $run.Output | Should -Be @('A')
            $run.Errors | Should -HaveCount 1
            "$($run.Errors[0])" | Should -BeLike '*nope.json*'
        }
    }
}
