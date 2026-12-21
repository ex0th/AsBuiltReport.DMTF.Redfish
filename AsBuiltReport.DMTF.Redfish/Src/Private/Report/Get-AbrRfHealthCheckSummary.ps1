function Get-AbrRfHealthCheckSummary {
    <#
    .SYNOPSIS
        Used by As Built Report to list all health check findings of a server.
    .NOTES
        Author:         Silas Süßmilch
        Github:         ex0th
    #>
    [CmdletBinding()]
    param (
    )

    begin {
        $LocalizedData = $reportTranslate.GetAbrRfHealthCheckSummary
    }

    process {
        try {
            if (-not $Healthcheck) {
                return
            }
            $Ordered = @(@($RfFindings | Where-Object { $_.Severity -eq 'Critical' }) + @($RfFindings | Where-Object { $_.Severity -ne 'Critical' }))
            $Obj = @(foreach ($Item in $Ordered) {
                    $Row = [PSCustomObject][ordered]@{
                        $LocalizedData.Area = $Item.Area
                        $LocalizedData.Severity = ConvertTo-RfText $Item.Severity -Label
                        $LocalizedData.Finding = $Item.Finding
                        $LocalizedData.Recommendation = ConvertTo-RfText $Item.Recommendation
                    }
                    $Row | Set-Style -Style $Item.Severity -Property $LocalizedData.Severity
                    $Row
                })
            Section -Style Heading2 $LocalizedData.Heading {
                if ($Obj.Count -eq 0) {
                    Paragraph ($LocalizedData.NoFindings -f $RfObjectName)
                } else {
                    Paragraph ($LocalizedData.Paragraph -f $RfObjectName, $Obj.Count)
                    BlankLine
                    Write-RfTable -InputObject $Obj -Title $LocalizedData.Heading -ColumnWidths 18, 12, 35, 35
                }
            }
        } catch {
            Write-PScriboMessage -IsWarning "$($MyInvocation.MyCommand.Name): $($_.Exception.Message)"
        }
    }

    end {}
}
