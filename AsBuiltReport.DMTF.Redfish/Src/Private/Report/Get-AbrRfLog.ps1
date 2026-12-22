function Get-AbrRfLog {
    <#
    .SYNOPSIS
        Used by As Built Report to summarise the hardware logs of a server.
    .NOTES
        Author:         Silas Süßmilch
        Github:         ex0th
        Credits:        Iain Brighton (@iainbrighton) - PScribo module
    .LINK
        https://github.com/ex0th/AsBuiltReport.DMTF.Redfish
    #>
    [CmdletBinding()]
    param (
    )

    begin {
        $LocalizedData = $reportTranslate.GetAbrRfLog
        Write-PScriboMessage ($LocalizedData.InfoLevel -f $InfoLevel.Logs)
    }

    process {
        try {
            if ([int]$InfoLevel.Logs -lt 1) {
                return
            }
            Write-PScriboMessage ($LocalizedData.Collecting -f $RfObjectName)

            $Logs = @(Get-RfLog -Connection $RfConnection -System $RfSystem -Manager $RfManager)
            if ($Logs.Count -eq 0) {
                return
            }
            $SummaryObj = @(foreach ($Log in $Logs) {
                    [PSCustomObject][ordered]@{
                        $LocalizedData.Log = $Log.Name
                        $LocalizedData.Entries = $(if ($Log.Truncated) { '> {0}' -f $Log.Count } else { $Log.Count })
                        $LocalizedData.Critical = $Log.Critical
                        $LocalizedData.Warning = $Log.Warning
                    }
                })
            $Maximum = $(if ([int]$Options.LogEntries -gt 0) { [int]$Options.LogEntries } else { 20 })
            $Relevant = @(foreach ($Log in $Logs) {
                    $Log.Entries | Where-Object { $_.Severity -in 'Critical', 'Warning' } | Sort-Object -Property @{ Expression = 'Created'; Descending = $true }, Message | Select-Object -First $Maximum
                })
            $EntryObj = @(foreach ($Entry in $Relevant) {
                    $Row = [PSCustomObject][ordered]@{
                        $LocalizedData.Log = $Entry.Log
                        $LocalizedData.Created = ConvertTo-RfText $Entry.Created
                        $LocalizedData.Severity = ConvertTo-RfText $Entry.Severity -Label
                        $LocalizedData.Message = ConvertTo-RfText $Entry.Message
                        $LocalizedData.Repaired = $(if ($RfVendor -eq 'HPE') { ConvertTo-RfText $Entry.Repaired } else { '--' })
                    }
                    if ($Healthcheck.Logs.OpenEvents -and $Entry.Severity -eq 'Critical' -and -not $Entry.Repaired) {
                        $Row | Set-Style -Style Critical -Property $LocalizedData.Severity
                    }
                    $Row
                })
            $Findings = @(if ($Healthcheck.Logs.OpenEvents) {
                    $Open = @($Logs | ForEach-Object { $_.Entries } | Where-Object { $_.Severity -eq 'Critical' -and -not $_.Repaired })
                    if ($Open.Count -gt 0) {
                        New-RfFinding -Finding ($LocalizedData.OpenFinding -f $Open.Count, (ConvertTo-RfText (@($Open | ForEach-Object { $_.Created } | Sort-Object -Descending)[0]))) -Recommendation $LocalizedData.OpenBP
                    }
                })
            Section -Style Heading2 $LocalizedData.Heading {
                Paragraph ($LocalizedData.Paragraph -f $RfObjectName)
                BlankLine
                Write-RfTable -InputObject $SummaryObj -Title $LocalizedData.Heading -ColumnWidths 40, 20, 20, 20
                if ($EntryObj.Count -gt 0) {
                    Section -Style Heading3 $LocalizedData.HeadingEntries {
                        Paragraph ($LocalizedData.ParagraphEntries -f $Maximum)
                        BlankLine
                        Write-RfTable -InputObject $EntryObj -Title $LocalizedData.HeadingEntries -ColumnWidths 12, 15, 13, 49, 11
                    }
                }
                Write-RfHealthCheck -Area $LocalizedData.Heading -Finding $Findings
            }
        } catch {
            Write-PScriboMessage -IsWarning ($LocalizedData.ErrorMessage -f $RfObjectName, $_.Exception.Message)
        }
    }

    end {}
}
