function Get-AbrRfCooling {
    <#
    .SYNOPSIS
        Used by As Built Report to document fans and temperatures.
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
        $LocalizedData = $reportTranslate.GetAbrRfCooling
        Write-PScriboMessage ($LocalizedData.InfoLevel -f $InfoLevel.Cooling)
    }

    process {
        try {
            if ([int]$InfoLevel.Cooling -lt 1) {
                return
            }
            Write-PScriboMessage ($LocalizedData.Collecting -f $RfObjectName)

            if (-not $RfChassis) {
                return
            }
            $Thermal = Get-RfThermal -Connection $RfConnection -Chassis $RfChassis
            if ($Thermal.Fans.Count -eq 0 -and $Thermal.Temperatures.Count -eq 0) {
                return
            }
            $FanObj = @(foreach ($Item in $Thermal.Fans) {
                    $Row = [PSCustomObject][ordered]@{
                        $LocalizedData.Fan = ConvertTo-RfText $Item.Name
                        $LocalizedData.Speed = ConvertTo-RfText $Item.Speed
                        $LocalizedData.Status = ConvertTo-RfStatus $Item
                    }
                    if ($Healthcheck.Cooling.Health -and $Item.Health -in 'Critical', 'Warning') {
                        $Row | Set-Style -Style $Item.Health -Property $LocalizedData.Status
                    }
                    $Row
                })
            # Level 1 shows the inlet and exhaust air, processors and every sensor that is not OK; level 2 shows all sensors.
            $Sensors = @($Thermal.Temperatures | Where-Object {
                    [int]$InfoLevel.Cooling -ge 2 -or $_.Health -in 'Critical', 'Warning' -or $_.Context -in 'Intake', 'Exhaust', 'CPU' -or $_.Name -match 'Inlet|Ambient|Exhaust|CPU'
                } | Where-Object {
                    # DTS sensors report the distance to the limit as a negative number.
                    [int]$InfoLevel.Cooling -ge 2 -or $_.Name -notmatch '\bDTS\b'
                })
            $SensorObj = @(foreach ($Item in $Sensors) {
                    $Row = [PSCustomObject][ordered]@{
                        $LocalizedData.Sensor = ConvertTo-RfText $Item.Name
                        $LocalizedData.Reading = '{0} °C' -f (ConvertTo-RfText $Item.Reading)
                        $LocalizedData.WarningLimit = $(if ($null -ne $Item.Warning) { '{0} °C' -f (ConvertTo-RfText $Item.Warning) } else { '--' })
                        $LocalizedData.CriticalLimit = $(if ($null -ne $Item.Critical) { '{0} °C' -f (ConvertTo-RfText $Item.Critical) } else { '--' })
                        $LocalizedData.Status = ConvertTo-RfStatus $Item
                    }
                    if ($Healthcheck.Cooling.Health -and $Item.Health -in 'Critical', 'Warning') {
                        $Row | Set-Style -Style $Item.Health -Property $LocalizedData.Status
                    }
                    $Row
                })
            $FanFindings = @(if ($Healthcheck.Cooling.Health) {
                    Get-RfHealthFinding -InputObject $Thermal.Fans -Text $LocalizedData.FanFinding -Recommendation $reportTranslate.RfCommon.HardwareBP
                })
            $SensorFindings = @(if ($Healthcheck.Cooling.Health) {
                    Get-RfHealthFinding -InputObject $Thermal.Temperatures -Text $LocalizedData.SensorFinding -Recommendation $LocalizedData.SensorBP
                })
            Section -Style Heading2 $LocalizedData.Heading {
                Paragraph ($LocalizedData.Paragraph -f $RfObjectName)
                BlankLine
                if ($FanObj.Count -gt 0) {
                    Section -Style Heading3 $LocalizedData.HeadingFans {
                        Write-RfTable -InputObject $FanObj -Title $LocalizedData.HeadingFans -ColumnWidths 50, 25, 25
                        Write-RfHealthCheck -Area $LocalizedData.HeadingFans -Finding $FanFindings
                    }
                }
                if ($SensorObj.Count -gt 0) {
                    Section -Style Heading3 $LocalizedData.HeadingTemperatures {
                        Write-RfTable -InputObject $SensorObj -Title $LocalizedData.HeadingTemperatures -ColumnWidths 40, 15, 15, 15, 15
                        Write-RfHealthCheck -Area $LocalizedData.HeadingTemperatures -Finding $SensorFindings
                    }
                }
            }
        } catch {
            Write-PScriboMessage -IsWarning ($LocalizedData.ErrorMessage -f $RfObjectName, $_.Exception.Message)
        }
    }

    end {}
}
