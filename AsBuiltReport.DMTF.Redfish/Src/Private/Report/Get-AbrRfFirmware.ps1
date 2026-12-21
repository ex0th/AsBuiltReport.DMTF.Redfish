function Get-AbrRfFirmware {
    <#
    .SYNOPSIS
        Used by As Built Report to document the installed firmware versions.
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
        $LocalizedData = $reportTranslate.GetAbrRfFirmware
        Write-PScriboMessage ($LocalizedData.InfoLevel -f $InfoLevel.Firmware)
    }

    process {
        try {
            if ([int]$InfoLevel.Firmware -lt 1) {
                return
            }
            Write-PScriboMessage ($LocalizedData.Collecting -f $RfObjectName)

            $Firmware = @(Get-RfFirmware -Connection $RfConnection -Vendor $RfVendor)
            if ($Firmware.Count -eq 0) {
                return
            }
            $HasLocation = (@($Firmware | Where-Object { $_.Location }).Count -gt 0)
            $HasDate = (@($Firmware | Where-Object { $_.ReleaseDate }).Count -gt 0)
            $Obj = @(foreach ($Item in $Firmware) {
                    $Row = [ordered]@{ $LocalizedData.Component = ConvertTo-RfText $Item.Name }
                    if ($HasLocation) {
                        $Row[$LocalizedData.Location] = ConvertTo-RfText $Item.Location
                    }
                    $Row[$LocalizedData.Version] = ConvertTo-RfText $Item.Version
                    if ($HasDate) {
                        $Row[$LocalizedData.ReleaseDate] = ConvertTo-RfText $Item.ReleaseDate
                    }
                    [PSCustomObject]$Row
                })
            $Widths = $(if ($HasLocation -and $HasDate) { 40, 22, 23, 15 } elseif ($HasLocation) { 45, 25, 30 } elseif ($HasDate) { 55, 28, 17 } else { 60, 40 })
            Section -Style Heading2 $LocalizedData.Heading {
                Paragraph ($LocalizedData.Paragraph -f $RfObjectName)
                BlankLine
                Write-RfTable -InputObject $Obj -Title $LocalizedData.Heading -ColumnWidths $Widths
            }
        } catch {
            Write-PScriboMessage -IsWarning ($LocalizedData.ErrorMessage -f $RfObjectName, $_.Exception.Message)
        }
    }

    end {}
}
