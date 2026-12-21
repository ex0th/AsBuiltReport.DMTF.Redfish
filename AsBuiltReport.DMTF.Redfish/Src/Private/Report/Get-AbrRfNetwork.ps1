function Get-AbrRfNetwork {
    <#
    .SYNOPSIS
        Used by As Built Report to document network adapters and their ports.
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
        $LocalizedData = $reportTranslate.GetAbrRfNetwork
        Write-PScriboMessage ($LocalizedData.InfoLevel -f $InfoLevel.Network)
    }

    process {
        try {
            if ([int]$InfoLevel.Network -lt 1) {
                return
            }
            Write-PScriboMessage ($LocalizedData.Collecting -f $RfObjectName)

            if (-not $RfChassis) {
                return
            }
            $Adapters = @(Get-RfNetworkAdapter -Connection $RfConnection -Chassis $RfChassis -System $RfSystem -Vendor $RfVendor)
            if ($Adapters.Count -eq 0) {
                return
            }
            $AdapterObj = @(foreach ($Item in $Adapters) {
                    $Row = [PSCustomObject][ordered]@{
                        $LocalizedData.Adapter = ConvertTo-RfText $Item.Name
                        $LocalizedData.Location = ConvertTo-RfText $Item.Location
                        $LocalizedData.Firmware = ConvertTo-RfText $Item.Firmware
                        $LocalizedData.SerialNumber = ConvertTo-RfText $Item.SerialNumber
                        $LocalizedData.PortCount = $Item.Ports.Count
                        $LocalizedData.Status = ConvertTo-RfStatus $Item
                    }
                    if ($Healthcheck.Network.Health -and $Item.Health -in 'Critical', 'Warning') {
                        $Row | Set-Style -Style $Item.Health -Property $LocalizedData.Status
                    }
                    $Row
                })
            $HasNeighbour = (@($Adapters | ForEach-Object { $_.Ports } | Where-Object { $_.Neighbour -or $_.NeighbourPort }).Count -gt 0)
            $PortObj = @(foreach ($Item in $Adapters) {
                    foreach ($Port in $Item.Ports) {
                        $Row = [ordered]@{
                            $LocalizedData.Location = ConvertTo-RfText $Item.Location
                            $LocalizedData.Port = ConvertTo-RfText $Port.Port
                            $LocalizedData.Addresses = ConvertTo-RfText $Port.Addresses
                            $LocalizedData.Link = ConvertTo-RfText $Port.Link -Label
                            $LocalizedData.Speed = $(if ($Port.SpeedGbps) { '{0} Gbit/s' -f (ConvertTo-RfText $Port.SpeedGbps) } else { '--' })
                        }
                        if ($HasNeighbour) {
                            $Row[$LocalizedData.Neighbour] = ConvertTo-RfText $Port.Neighbour
                            $Row[$LocalizedData.NeighbourPort] = ConvertTo-RfText $Port.NeighbourPort
                        }
                        [PSCustomObject]$Row
                    }
                })
            $Findings = @(if ($Healthcheck.Network.Health) {
                    Get-RfHealthFinding -InputObject $Adapters -Text $LocalizedData.HealthFinding -Recommendation $LocalizedData.HealthBP
                })
            Section -Style Heading2 $LocalizedData.Heading {
                Paragraph ($LocalizedData.Paragraph -f $RfObjectName)
                BlankLine
                Section -Style Heading3 $LocalizedData.HeadingAdapters {
                    Write-RfTable -InputObject $AdapterObj -Title $LocalizedData.HeadingAdapters -ColumnWidths 38, 18, 14, 14, 7, 9
                    Write-RfHealthCheck -Area $LocalizedData.HeadingAdapters -Finding $Findings
                }
                if ($PortObj.Count -gt 0) {
                    Section -Style Heading3 $LocalizedData.HeadingPorts {
                        Write-RfTable -InputObject $PortObj -Title $LocalizedData.HeadingPorts -ColumnWidths $(if ($HasNeighbour) { 18, 7, 19, 8, 12, 18, 18 } else { 30, 10, 30, 12, 18 })
                    }
                }
            }
        } catch {
            Write-PScriboMessage -IsWarning ($LocalizedData.ErrorMessage -f $RfObjectName, $_.Exception.Message)
        }
    }

    end {}
}
