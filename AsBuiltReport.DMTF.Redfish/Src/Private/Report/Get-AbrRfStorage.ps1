function Get-AbrRfStorage {
    <#
    .SYNOPSIS
        Used by As Built Report to document storage controllers, drives and volumes of a server.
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
        $LocalizedData = $reportTranslate.GetAbrRfStorage
        Write-PScriboMessage ($LocalizedData.InfoLevel -f $InfoLevel.Storage)
    }

    process {
        try {
            if ([int]$InfoLevel.Storage -lt 1) {
                return
            }
            Write-PScriboMessage ($LocalizedData.Collecting -f $RfObjectName)

            $Controllers = @(Get-RfStorage -Connection $RfConnection -System $RfSystem -Vendor $RfVendor)
            if ($Controllers.Count -eq 0) {
                return
            }
            $ControllerObj = @(foreach ($Item in $Controllers) {
                    $Row = [PSCustomObject][ordered]@{
                        $LocalizedData.Controller = ConvertTo-RfText $Item.Name
                        $LocalizedData.Location = ConvertTo-RfText $Item.Location
                        $LocalizedData.Firmware = ConvertTo-RfText $Item.Firmware
                        $LocalizedData.Cache = $(if ([double]$Item.CacheMiB -gt 0) { '{0} MiB' -f $Item.CacheMiB } else { '--' })
                        $LocalizedData.SerialNumber = ConvertTo-RfText $Item.SerialNumber
                        $LocalizedData.DriveCount = $Item.Drives.Count
                        $LocalizedData.Status = ConvertTo-RfStatus $Item
                    }
                    if ($Healthcheck.Storage.ControllerHealth -and $Item.Health -in 'Critical', 'Warning') {
                        $Row | Set-Style -Style $Item.Health -Property $LocalizedData.Status
                    }
                    $Row
                })
            $ControllerFindings = @(if ($Healthcheck.Storage.ControllerHealth) {
                    Get-RfHealthFinding -InputObject $Controllers -Text $LocalizedData.ControllerFinding -Recommendation $reportTranslate.RfCommon.HardwareBP
                })
            Section -Style Heading2 $LocalizedData.Heading {
                Paragraph ($LocalizedData.Paragraph -f $RfObjectName)
                BlankLine
                Section -Style Heading3 $LocalizedData.HeadingControllers {
                    Write-RfTable -InputObject $ControllerObj -Title $LocalizedData.HeadingControllers -ColumnWidths 27, 16, 13, 10, 14, 8, 12
                    Write-RfHealthCheck -Area $LocalizedData.HeadingControllers -Finding $ControllerFindings
                }
                $Drives = @($Controllers | ForEach-Object { $_.Drives })
                if ($Drives.Count -gt 0) {
                    $DriveObj = @(foreach ($Item in $Drives) {
                            $Row = [PSCustomObject][ordered]@{
                                $LocalizedData.Bay = ConvertTo-RfText $Item.Location
                                $LocalizedData.Model = ConvertTo-RfText (Join-RfModel $Item.Manufacturer $Item.Model)
                                $LocalizedData.Capacity = ConvertTo-RfText (ConvertTo-RfSize $Item.CapacityBytes)
                                $LocalizedData.Media = ConvertTo-RfText (@($Item.Protocol, $Item.MediaType | Where-Object { $_ }) -join ' ')
                                $LocalizedData.Firmware = ConvertTo-RfText $Item.Firmware
                                $LocalizedData.SerialNumber = ConvertTo-RfText $Item.SerialNumber
                                $LocalizedData.LifeLeft = $(if ($null -ne $Item.LifeLeftPercent) { '{0} %' -f (ConvertTo-RfText $Item.LifeLeftPercent) } else { '--' })
                                $LocalizedData.Status = ConvertTo-RfStatus $Item
                            }
                            if ($Healthcheck.Storage.DriveHealth) {
                                if ($Item.Health -in 'Critical', 'Warning') {
                                    $Row | Set-Style -Style $Item.Health -Property $LocalizedData.Status
                                } elseif ($Item.FailurePredicted) {
                                    $Row | Set-Style -Style Warning -Property $LocalizedData.Status
                                }
                            }
                            if ($Healthcheck.Storage.DriveLife -and $null -ne $Item.LifeLeftPercent -and [double]$Item.LifeLeftPercent -le 10) {
                                $Row | Set-Style -Style Warning -Property $LocalizedData.LifeLeft
                            }
                            $Row
                        })
                    $DriveFindings = @(
                        if ($Healthcheck.Storage.DriveHealth) {
                            Get-RfHealthFinding -InputObject $Drives -Property Location -Text $LocalizedData.DriveFinding -Recommendation $LocalizedData.DriveBP
                            $Predicted = @($Drives | Where-Object { $_.FailurePredicted -and $_.Health -notin 'Critical', 'Warning' })
                            if ($Predicted.Count -gt 0) {
                                New-RfFinding -Finding ($LocalizedData.PredictedFinding -f (@($Predicted | ForEach-Object { $_.Location }) -join ', ')) -Recommendation $LocalizedData.DriveBP
                            }
                        }
                        if ($Healthcheck.Storage.DriveLife) {
                            $Worn = @($Drives | Where-Object { $null -ne $_.LifeLeftPercent -and [double]$_.LifeLeftPercent -le 10 })
                            if ($Worn.Count -gt 0) {
                                New-RfFinding -Finding ($LocalizedData.LifeFinding -f (@($Worn | ForEach-Object { '{0} ({1} %)' -f $_.Location, (ConvertTo-RfText $_.LifeLeftPercent) }) -join ', ')) -Recommendation $LocalizedData.LifeBP
                            }
                        }
                    )
                    Section -Style Heading3 $LocalizedData.HeadingDrives {
                        Write-RfTable -InputObject $DriveObj -Title $LocalizedData.HeadingDrives -ColumnWidths 14, 24, 10, 11, 10, 15, 8, 8
                        Write-RfHealthCheck -Area $LocalizedData.HeadingDrives -Finding $DriveFindings
                    }
                }
                $Volumes = @($Controllers | ForEach-Object { $_.Volumes })
                if ($Volumes.Count -gt 0) {
                    $VolumeObj = @(foreach ($Item in $Volumes) {
                            $Row = [PSCustomObject][ordered]@{
                                $LocalizedData.Volume = ConvertTo-RfText $Item.Name
                                $LocalizedData.Raid = ConvertTo-RfText $Item.Raid
                                $LocalizedData.Capacity = ConvertTo-RfText (ConvertTo-RfSize $Item.CapacityBytes)
                                $LocalizedData.Members = ConvertTo-RfText $Item.Drives
                                $LocalizedData.Status = ConvertTo-RfStatus $Item
                            }
                            if ($Healthcheck.Storage.VolumeHealth -and $Item.Health -in 'Critical', 'Warning') {
                                $Row | Set-Style -Style $Item.Health -Property $LocalizedData.Status
                            }
                            $Row
                        })
                    $VolumeFindings = @(if ($Healthcheck.Storage.VolumeHealth) {
                            Get-RfHealthFinding -InputObject $Volumes -Text $LocalizedData.VolumeFinding -Recommendation $LocalizedData.VolumeBP
                        })
                    Section -Style Heading3 $LocalizedData.HeadingVolumes {
                        Write-RfTable -InputObject $VolumeObj -Title $LocalizedData.HeadingVolumes -ColumnWidths 26, 12, 12, 38, 12
                        Write-RfHealthCheck -Area $LocalizedData.HeadingVolumes -Finding $VolumeFindings
                    }
                }
            }
        } catch {
            Write-PScriboMessage -IsWarning ($LocalizedData.ErrorMessage -f $RfObjectName, $_.Exception.Message)
        }
    }

    end {}
}
