function Get-AbrRfPower {
    <#
    .SYNOPSIS
        Used by As Built Report to document power supplies and power consumption.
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
        $LocalizedData = $reportTranslate.GetAbrRfPower
        Write-PScriboMessage ($LocalizedData.InfoLevel -f $InfoLevel.Power)
    }

    process {
        try {
            if ([int]$InfoLevel.Power -lt 1) {
                return
            }
            Write-PScriboMessage ($LocalizedData.Collecting -f $RfObjectName)

            if (-not $RfChassis) {
                return
            }
            $Power = Get-RfPower -Connection $RfConnection -Chassis $RfChassis
            if ($Power.Supplies.Count -eq 0) {
                return
            }
            $Obj = @(foreach ($Item in $Power.Supplies) {
                    $Row = [PSCustomObject][ordered]@{
                        $LocalizedData.PowerSupply = ConvertTo-RfText $Item.Name
                        $LocalizedData.Model = ConvertTo-RfText (Join-RfModel $Item.Manufacturer $Item.Model)
                        $LocalizedData.PartNumber = ConvertTo-RfText $Item.PartNumber
                        $LocalizedData.SerialNumber = ConvertTo-RfText $Item.SerialNumber
                        $LocalizedData.Firmware = ConvertTo-RfText $Item.Firmware
                        $LocalizedData.Capacity = $(if ([double]$Item.CapacityWatts -gt 0) { '{0} W' -f (ConvertTo-RfText ([double]$Item.CapacityWatts)) } else { '--' })
                        $LocalizedData.Output = $(if ($null -ne $Item.OutputWatts) { '{0} W' -f [math]::Round([double]$Item.OutputWatts) } else { '--' })
                        $LocalizedData.Status = ConvertTo-RfStatus $Item
                    }
                    if ($Healthcheck.Power.Health -and $Item.Health -in 'Critical', 'Warning') {
                        $Row | Set-Style -Style $Item.Health -Property $LocalizedData.Status
                    }
                    $Row
                })
            $Summary = [ordered]@{
                $LocalizedData.Redundancy = $(if ($Power.RedundancyMode) { ConvertTo-RfText $Power.RedundancyMode } else { '--' })
                $LocalizedData.RedundancyStatus = ConvertTo-RfText $(if ($Power.RedundancyHealth) { $Power.RedundancyHealth } else { $Power.RedundancyState }) -Label
                $LocalizedData.Consumed = $(if ($null -ne $Power.ConsumedWatts) { '{0} W' -f [math]::Round([double]$Power.ConsumedWatts) } else { '--' })
                $LocalizedData.Average = $(if ($null -ne $Power.AverageWatts) { '{0} W' -f [math]::Round([double]$Power.AverageWatts) } else { '--' })
                $LocalizedData.Maximum = $(if ($null -ne $Power.MaximumWatts) { '{0} W' -f [math]::Round([double]$Power.MaximumWatts) } else { '--' })
            }
            $SummaryObj = [PSCustomObject]$Summary
            $Findings = @(
                if ($Healthcheck.Power.Health) {
                    Get-RfHealthFinding -InputObject $Power.Supplies -Text $LocalizedData.HealthFinding -Recommendation $LocalizedData.HealthBP
                }
                if ($Healthcheck.Power.Redundancy) {
                    if ($Power.RedundancyHealth -in 'Critical', 'Warning') {
                        $SummaryObj | Set-Style -Style $Power.RedundancyHealth -Property $LocalizedData.RedundancyStatus
                        New-RfFinding -Severity $Power.RedundancyHealth -Finding $LocalizedData.RedundancyFinding -Recommendation $LocalizedData.HealthBP
                    } elseif ($Power.Supplies.Count -eq 1) {
                        New-RfFinding -Finding $LocalizedData.SingleFinding -Recommendation $LocalizedData.SingleBP
                    }
                }
            )
            Section -Style Heading2 $LocalizedData.Heading {
                Paragraph ($LocalizedData.Paragraph -f $RfObjectName)
                BlankLine
                Write-RfTable -InputObject $SummaryObj -Title $LocalizedData.Heading -List -ColumnWidths 40, 60
                Section -Style Heading3 $LocalizedData.HeadingSupplies {
                    Write-RfTable -InputObject $Obj -Title $LocalizedData.HeadingSupplies -ColumnWidths 9, 26, 14, 15, 10, 9, 8, 9
                    Write-RfHealthCheck -Area $LocalizedData.Heading -Finding $Findings
                }
            }
        } catch {
            Write-PScriboMessage -IsWarning ($LocalizedData.ErrorMessage -f $RfObjectName, $_.Exception.Message)
        }
    }

    end {}
}
