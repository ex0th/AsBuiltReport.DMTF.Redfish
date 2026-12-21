function Get-AbrRfProcessor {
    <#
    .SYNOPSIS
        Used by As Built Report to document the processors of a server.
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
        $LocalizedData = $reportTranslate.GetAbrRfProcessor
        Write-PScriboMessage ($LocalizedData.InfoLevel -f $InfoLevel.Processor)
    }

    process {
        try {
            if ([int]$InfoLevel.Processor -lt 1) {
                return
            }
            Write-PScriboMessage ($LocalizedData.Collecting -f $RfObjectName)

            $Processors = @(foreach ($Item in @(Get-RfCollection -Connection $RfConnection -Uri (Get-RfValue $RfSystem 'Processors'))) {
                    if ((Get-RfValue $Item 'Status.State') -ne 'Absent') {
                        [PSCustomObject]@{
                            Name = Get-RfValue $Item 'Socket', 'Name', 'Id'
                            Type = Get-RfValue $Item 'ProcessorType'
                            Model = ([string](Get-RfValue $Item 'Model', 'Version', 'Name')) -replace '\s+', ' '
                            Cores = Get-RfValue $Item 'TotalCores'
                            Threads = Get-RfValue $Item 'TotalThreads'
                            MaxSpeed = Get-RfValue $Item 'MaxSpeedMHz'
                            Health = Get-RfValue $Item 'Status.Health'
                            State = Get-RfValue $Item 'Status.State'
                        }
                    }
                })
            if ($Processors.Count -eq 0) {
                return
            }
            $Obj = @(foreach ($Item in ($Processors | Sort-Object -Property Type, Name)) {
                    $Row = [PSCustomObject][ordered]@{
                        $LocalizedData.Socket = ConvertTo-RfText $Item.Name
                        $LocalizedData.Type = ConvertTo-RfText $Item.Type
                        $LocalizedData.Model = ConvertTo-RfText $Item.Model
                        $LocalizedData.Cores = ConvertTo-RfText $Item.Cores
                        $LocalizedData.Threads = ConvertTo-RfText $Item.Threads
                        $LocalizedData.MaxSpeed = ConvertTo-RfText $Item.MaxSpeed
                        $LocalizedData.Status = ConvertTo-RfStatus $Item
                    }
                    if ($Healthcheck.Processor.Health -and $Item.Health -in 'Critical', 'Warning') {
                        $Row | Set-Style -Style $Item.Health -Property $LocalizedData.Status
                    }
                    $Row
                })
            $Findings = @(if ($Healthcheck.Processor.Health) {
                    Get-RfHealthFinding -InputObject $Processors -Text $LocalizedData.HealthFinding -Recommendation $reportTranslate.RfCommon.HardwareBP
                })
            Section -Style Heading2 $LocalizedData.Heading {
                Paragraph ($LocalizedData.Paragraph -f $RfObjectName)
                BlankLine
                Write-RfTable -InputObject $Obj -Title $LocalizedData.Heading -ColumnWidths 15, 9, 38, 9, 9, 10, 10
                Write-RfHealthCheck -Area $LocalizedData.Heading -Finding $Findings
            }
        } catch {
            Write-PScriboMessage -IsWarning ($LocalizedData.ErrorMessage -f $RfObjectName, $_.Exception.Message)
        }
    }

    end {}
}
