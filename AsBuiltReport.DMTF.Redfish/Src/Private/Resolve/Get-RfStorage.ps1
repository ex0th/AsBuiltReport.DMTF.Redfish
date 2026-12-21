function Get-RfStorage {
    <#
    .SYNOPSIS
        Returns the storage controllers of a system with their drives and volumes in one vendor-neutral format.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [Object] $Connection,
        [Parameter(Mandatory)] [Object] $System,
        [String] $Vendor = 'Other'
    )

    $Result = New-Object -TypeName System.Collections.Generic.List[Object]
    foreach ($Storage in @(Get-RfCollection -Connection $Connection -Uri (Get-RfValue $System 'Storage'))) {
        # Newer services list controllers in a collection, older ones in an array of the storage resource.
        $Controllers = @(Get-RfCollection -Connection $Connection -Uri (Get-RfValue $Storage 'Controllers'))
        if ($Controllers.Count -eq 0) {
            $Controllers = @(Get-RfValue $Storage 'StorageControllers' | Where-Object { $_ })
        }
        $Controller = $Controllers | Select-Object -First 1
        $Name = Get-RfValue $Controller 'Model', 'Name'
        if (-not $Name) {
            $Name = Get-RfValue $Storage 'Name', 'Id'
        }
        $DriveById = @{}
        $Drives = foreach ($Drive in @(Get-RfCollection -Connection $Connection -Uri @(Get-RfValue $Storage 'Drives' | Where-Object { $_ }))) {
            if ((Get-RfValue $Drive 'Status.State') -eq 'Absent') {
                continue
            }
            $Bay = Get-RfValue $Drive 'PhysicalLocation.PartLocation.ServiceLabel', 'Location.0.Info', 'PhysicalLocation.Info'
            if (-not $Bay) {
                $Ordinal = Get-RfValue $Drive 'PhysicalLocation.PartLocation.LocationOrdinalValue'
                $Bay = $(if ($null -ne $Ordinal) { "Bay $Ordinal" } else { Get-RfValue $Drive 'Name', 'Id' })
            }
            $Id = Get-RfValue $Drive '@odata.id'
            if ($Id) {
                $DriveById[$Id] = $Bay
            }
            [PSCustomObject]@{
                Location = $Bay
                Manufacturer = Get-RfValue $Drive 'Manufacturer'
                Model = Get-RfValue $Drive 'Model'
                SerialNumber = Get-RfValue $Drive 'SerialNumber'
                Firmware = Get-RfValue $Drive 'Revision', 'FirmwareVersion'
                CapacityBytes = Get-RfValue $Drive 'CapacityBytes'
                MediaType = Get-RfValue $Drive 'MediaType'
                Protocol = Get-RfValue $Drive 'Protocol'
                LifeLeftPercent = Get-RfValue $Drive 'PredictedMediaLifeLeftPercent'
                FailurePredicted = ((Get-RfValue $Drive 'FailurePredicted') -eq $true)
                Health = Get-RfValue $Drive 'Status.Health'
                State = Get-RfValue $Drive 'Status.State'
            }
        }
        $Volumes = foreach ($Volume in @(Get-RfCollection -Connection $Connection -Uri (Get-RfValue $Storage 'Volumes'))) {
            $Raid = Get-RfValue $Volume 'RAIDType', 'VolumeType'
            # Dell lists physical disks without a RAID volume as RawDevice.
            if ($Raid -eq 'RawDevice') {
                continue
            }
            [PSCustomObject]@{
                Name = Get-RfValue $Volume 'DisplayName', 'Name', 'Id'
                Raid = ([string]$Raid -replace '^RAID(?=\d)', 'RAID ')
                CapacityBytes = Get-RfValue $Volume 'CapacityBytes', 'Capacity.Data.AllocatedBytes'
                Drives = @(@(Get-RfValue $Volume 'Links.Drives') | Where-Object { $_ } | ForEach-Object {
                        $Link = [string](Get-RfValue $_ '@odata.id')
                        if ($DriveById.ContainsKey($Link)) { $DriveById[$Link] } else { $Link.TrimEnd('/').Split('/')[-1] }
                    })
                Health = Get-RfValue $Volume 'Status.Health'
                State = Get-RfValue $Volume 'Status.State'
            }
        }
        $Result.Add([PSCustomObject]@{
                Name = $Name
                Location = Get-RfValue $Controller 'Location.PartLocation.ServiceLabel', 'PhysicalLocation.PartLocation.ServiceLabel', 'Id'
                SerialNumber = Get-RfValue $Controller 'SerialNumber'
                Firmware = Get-RfValue $Controller 'FirmwareVersion'
                CacheMiB = Get-RfValue $Controller 'CacheSummary.TotalCacheSizeMiB'
                Health = Get-RfValue $Controller 'Status.Health'
                State = Get-RfValue $Controller 'Status.State'
                Drives = @($Drives)
                Volumes = @($Volumes)
            })
    }
    if ($Vendor -eq 'HPE') {
        # Smart Array controllers of Gen10 are only listed in the HPE part of iLO 5.
        foreach ($Item in @(Get-RfHpeSmartStorage -Connection $Connection -System $System)) {
            $Known = @($Result | Where-Object { $_.SerialNumber -and $_.SerialNumber -eq $Item.SerialNumber })
            if ($Known.Count -eq 0) {
                $Result.Add($Item)
            }
        }
    }
    $Result
}
