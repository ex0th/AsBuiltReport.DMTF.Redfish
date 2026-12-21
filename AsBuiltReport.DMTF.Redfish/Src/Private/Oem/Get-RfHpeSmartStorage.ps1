function Get-RfHpeSmartStorage {
    <#
    .SYNOPSIS
        Returns HPE Smart Array controllers from the OEM resource SmartStorage in the format of Get-RfStorage.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [Object] $Connection,
        [Parameter(Mandatory)] [Object] $System
    )

    $SmartStorage = Get-RfResource -Connection $Connection -Uri (Get-RfValue $System 'Oem.Hpe.Links.SmartStorage')
    foreach ($Link in 'Links.ArrayControllers', 'Links.HostBusAdapters') {
        foreach ($Controller in @(Get-RfCollection -Connection $Connection -Uri (Get-RfValue $SmartStorage $Link))) {
            $DriveById = @{}
            $Drives = foreach ($Drive in @(Get-RfCollection -Connection $Connection -Uri (Get-RfValue $Controller 'Links.PhysicalDrives'))) {
                $Location = Get-RfValue $Drive 'Location'
                $DriveById[[string](Get-RfValue $Drive '@odata.id')] = $Location
                # Used endurance in percent; values above 255 are not defined by the NVMe and SATA specifications.
                $Used = Get-RfValue $Drive 'SSDEnduranceUtilizationPercentage'
                $Capacity = Get-RfValue $Drive 'CapacityMiB'
                [PSCustomObject]@{
                    Location = $Location
                    Manufacturer = Get-RfValue $Drive 'Manufacturer'
                    Model = Get-RfValue $Drive 'Model'
                    SerialNumber = Get-RfValue $Drive 'SerialNumber'
                    Firmware = Get-RfValue $Drive 'FirmwareVersion.Current.VersionString'
                    CapacityBytes = $(if ($Capacity) { [double]$Capacity * 1MB })
                    MediaType = Get-RfValue $Drive 'MediaType'
                    Protocol = Get-RfValue $Drive 'InterfaceType'
                    LifeLeftPercent = $(if ($null -ne $Used -and [int]$Used -le 255 -and (Get-RfValue $Drive 'MediaType') -ne 'HDD') { [math]::Max(0, 100 - [int]$Used) })
                    FailurePredicted = (@(Get-RfValue $Drive 'DiskDriveStatusReasons') -match 'PredictiveFail').Count -gt 0
                    Health = Get-RfValue $Drive 'Status.Health'
                    State = Get-RfValue $Drive 'Status.State'
                }
            }
            $Volumes = foreach ($Volume in @(Get-RfCollection -Connection $Connection -Uri (Get-RfValue $Controller 'Links.LogicalDrives'))) {
                $Capacity = Get-RfValue $Volume 'CapacityMiB'
                $DataDrives = Get-RfResource -Connection $Connection -Uri (Get-RfValue $Volume 'Links.DataDrives')
                [PSCustomObject]@{
                    Name = Get-RfValue $Volume 'LogicalDriveName', 'LogicalDriveNumber', 'Id'
                    Raid = 'RAID {0}' -f (Get-RfValue $Volume 'Raid')
                    CapacityBytes = $(if ($Capacity) { [double]$Capacity * 1MB })
                    Drives = @(@(Get-RfValue $DataDrives 'Members') | Where-Object { $_ } | ForEach-Object { $DriveById[[string](Get-RfValue $_ '@odata.id')] } | Where-Object { $_ })
                    Health = Get-RfValue $Volume 'Status.Health'
                    State = Get-RfValue $Volume 'Status.State'
                }
            }
            [PSCustomObject]@{
                Name = Get-RfValue $Controller 'Model', 'Name'
                Location = Get-RfValue $Controller 'Location', 'Id'
                SerialNumber = Get-RfValue $Controller 'SerialNumber'
                Firmware = Get-RfValue $Controller 'FirmwareVersion.Current.VersionString'
                CacheMiB = Get-RfValue $Controller 'CacheMemorySizeMiB'
                Health = Get-RfValue $Controller 'Status.Health'
                State = Get-RfValue $Controller 'Status.State'
                Drives = @($Drives)
                Volumes = @($Volumes)
            }
        }
    }
}
