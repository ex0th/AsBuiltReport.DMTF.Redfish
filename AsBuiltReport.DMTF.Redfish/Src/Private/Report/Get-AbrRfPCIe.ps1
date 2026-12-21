function Get-AbrRfPCIe {
    <#
    .SYNOPSIS
        Used by As Built Report to document the PCIe devices of a server.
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
        $LocalizedData = $reportTranslate.GetAbrRfPCIe
        Write-PScriboMessage ($LocalizedData.InfoLevel -f $InfoLevel.PCIe)
    }

    process {
        try {
            if ([int]$InfoLevel.PCIe -lt 1) {
                return
            }
            Write-PScriboMessage ($LocalizedData.Collecting -f $RfObjectName)

            # Some services link the devices in the system, others in the chassis.
            $Devices = @(Get-RfCollection -Connection $RfConnection -Uri @(Get-RfValue $RfSystem 'PCIeDevices' | Where-Object { $_ }))
            if ($Devices.Count -eq 0) {
                $Devices = @(Get-RfCollection -Connection $RfConnection -Uri (Get-RfValue $RfChassis 'PCIeDevices'))
            }
            $Obj = @(foreach ($Item in $Devices) {
                    if ((Get-RfValue $Item 'Status.State') -eq 'Absent') {
                        continue
                    }
                    $Name = [string](Get-RfValue $Item 'Name', 'Model', 'Id')
                    # Chipset functions are not adapters; they are listed from level 2.
                    if ([int]$InfoLevel.PCIe -lt 2 -and $Name -match 'Chipset|Root Port|DMI3|Registers|LPC|Graphics Controller|Embedded Video') {
                        continue
                    }
                    $Model = Get-RfValue $Item 'Model'
                    $Manufacturer = Get-RfValue $Item 'Manufacturer'
                    if ([int]$InfoLevel.PCIe -lt 2 -and -not $Model -and ($Name -eq 'Adapter' -or $Name -eq $Manufacturer)) {
                        continue
                    }
                    $Slot = Get-RfValue $Item 'Slot.Location.PartLocation.ServiceLabel', 'Location.PartLocation.ServiceLabel', 'Id'
                    # Plain numbers are bus addresses or list positions and not slots.
                    if ($Slot -match '^[\d-]+$') {
                        $Slot = $null
                    }
                    [PSCustomObject][ordered]@{
                        $LocalizedData.Device = ConvertTo-RfText $Name
                        $LocalizedData.Slot = ConvertTo-RfText $Slot
                        $LocalizedData.Manufacturer = ConvertTo-RfText $Manufacturer
                        $LocalizedData.Model = $(if ($Model -and $Model -ne 'N/A') { ConvertTo-RfText $Model } else { '--' })
                        $LocalizedData.Firmware = ConvertTo-RfText (Get-RfValue $Item 'FirmwareVersion')
                    }
                })
            if ($Obj.Count -eq 0) {
                return
            }
            Section -Style Heading2 $LocalizedData.Heading {
                Paragraph ($LocalizedData.Paragraph -f $RfObjectName)
                BlankLine
                Write-RfTable -InputObject $Obj -Title $LocalizedData.Heading -ColumnWidths 36, 14, 18, 18, 14
            }
        } catch {
            Write-PScriboMessage -IsWarning ($LocalizedData.ErrorMessage -f $RfObjectName, $_.Exception.Message)
        }
    }

    end {}
}
