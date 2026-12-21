function Get-AbrRfMemory {
    <#
    .SYNOPSIS
        Used by As Built Report to document the memory modules of a server.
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
        $LocalizedData = $reportTranslate.GetAbrRfMemory
        Write-PScriboMessage ($LocalizedData.InfoLevel -f $InfoLevel.Memory)
    }

    process {
        try {
            if ([int]$InfoLevel.Memory -lt 1) {
                return
            }
            Write-PScriboMessage ($LocalizedData.Collecting -f $RfObjectName)

            $All = @(foreach ($Item in @(Get-RfCollection -Connection $RfConnection -Uri (Get-RfValue $RfSystem 'Memory'))) {
                    $Capacity = Get-RfValue $Item 'CapacityMiB'
                    [PSCustomObject]@{
                        Name = Get-RfValue $Item 'DeviceLocator', 'Name', 'Id'
                        Installed = ((Get-RfValue $Item 'Status.State') -ne 'Absent' -and [double]$Capacity -gt 0)
                        CapacityGiB = $(if ($Capacity) { [double]$Capacity / 1024 })
                        Type = (@((Get-RfValue $Item 'MemoryDeviceType'), (Get-RfValue $Item 'BaseModuleType')) | Where-Object { $_ }) -join ' '
                        Speed = Get-RfValue $Item 'OperatingSpeedMhz', 'AllowedSpeedsMHz.0'
                        Manufacturer = Get-RfValue $Item 'Manufacturer'
                        PartNumber = Get-RfValue $Item 'PartNumber'
                        SerialNumber = Get-RfValue $Item 'SerialNumber'
                        Health = Get-RfValue $Item 'Status.Health'
                        State = Get-RfValue $Item 'Status.State'
                    }
                })
            if ($All.Count -eq 0) {
                return
            }
            $Installed = @($All | Where-Object { $_.Installed })
            $Total = ($Installed | Measure-Object -Property CapacityGiB -Sum).Sum
            # Natural order: DIMM 2 before DIMM 10.
            $Shown = @($(if ($Options.ShowEmptyDimmSlots) { $All } else { $Installed }) | Sort-Object -Property { [regex]::Replace([string]$_.Name, '\d+', { param ($Match) $Match.Value.PadLeft(4, '0') }) })
            $Obj = @(foreach ($Item in $Shown) {
                    $Row = [PSCustomObject][ordered]@{
                        $LocalizedData.Slot = ConvertTo-RfText $Item.Name
                        $LocalizedData.Capacity = $(if ($Item.Installed) { '{0} GiB' -f (ConvertTo-RfText $Item.CapacityGiB) } else { '--' })
                        $LocalizedData.Type = ConvertTo-RfText $Item.Type
                        $LocalizedData.Speed = $(if ($Item.Installed) { ConvertTo-RfText $Item.Speed } else { '--' })
                        $LocalizedData.Manufacturer = ConvertTo-RfText $Item.Manufacturer
                        $LocalizedData.PartNumber = ConvertTo-RfText $Item.PartNumber
                        $LocalizedData.SerialNumber = ConvertTo-RfText $Item.SerialNumber
                        $LocalizedData.Status = ConvertTo-RfStatus $Item
                    }
                    if ($Healthcheck.Memory.Health -and $Item.Health -in 'Critical', 'Warning') {
                        $Row | Set-Style -Style $Item.Health -Property $LocalizedData.Status
                    }
                    $Row
                })
            $Findings = @(if ($Healthcheck.Memory.Health) {
                    Get-RfHealthFinding -InputObject $All -Text $LocalizedData.HealthFinding -Recommendation $reportTranslate.RfCommon.HardwareBP
                })
            Section -Style Heading2 $LocalizedData.Heading {
                # Some controllers list populated modules only, so the number of slots is given only if empty slots are listed.
                if ($All.Count -gt $Installed.Count) {
                    Paragraph ($LocalizedData.ParagraphSlots -f $RfObjectName, $Installed.Count, $All.Count, (ConvertTo-RfText ([double]$Total)))
                } else {
                    Paragraph ($LocalizedData.Paragraph -f $RfObjectName, $Installed.Count, (ConvertTo-RfText ([double]$Total)))
                }
                BlankLine
                if ($Obj.Count -gt 0) {
                    Write-RfTable -InputObject $Obj -Title $LocalizedData.Heading -ColumnWidths 15, 9, 13, 9, 14, 17, 14, 9
                }
                Write-RfHealthCheck -Area $LocalizedData.Heading -Finding $Findings
            }
        } catch {
            Write-PScriboMessage -IsWarning ($LocalizedData.ErrorMessage -f $RfObjectName, $_.Exception.Message)
        }
    }

    end {}
}
