function Get-RfNetworkAdapter {
    <#
    .SYNOPSIS
        Returns the network adapters of a chassis with their ports and, if reported, the LLDP neighbour.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [Object] $Connection,
        [Parameter(Mandatory)] [Object] $Chassis,
        [Parameter(Mandatory)] [Object] $System,
        [String] $Vendor = 'Other'
    )

    $Result = New-Object -TypeName System.Collections.Generic.List[Object]
    foreach ($Adapter in @(Get-RfCollection -Connection $Connection -Uri (Get-RfValue $Chassis 'NetworkAdapters'))) {
        if ((Get-RfValue $Adapter 'Status.State') -eq 'Absent') {
            continue
        }
        $PortUri = Get-RfValue $Adapter 'Ports', 'Controllers.0.Links.Ports'
        $Ports = @(Get-RfCollection -Connection $Connection -Uri $PortUri)
        if ($Ports.Count -eq 0) {
            $Ports = @(Get-RfCollection -Connection $Connection -Uri (Get-RfValue $Adapter 'NetworkPorts'))
        }
        # iDRAC lists the world wide node name at Fibre Channel ports. Zoning needs the port name, which is a property
        # of the device function.
        $PortNames = @{}
        if (@($Ports | Where-Object { Get-RfValue $_ 'FibreChannel.AssociatedWorldWideNames' }).Count -gt 0) {
            foreach ($Function in @(Get-RfCollection -Connection $Connection -Uri (Get-RfValue $Adapter 'NetworkDeviceFunctions'))) {
                $Wwpn = Get-RfValue $Function 'FibreChannel.WWPN', 'FibreChannel.PermanentWWPN'
                if (-not $Wwpn) {
                    continue
                }
                foreach ($Path in 'Links.PhysicalNetworkPortAssignment.@odata.id', 'Links.PhysicalPortAssignment.@odata.id') {
                    $PortLink = Get-RfValue $Function $Path
                    if ($PortLink -and -not $PortNames.ContainsKey($PortLink)) {
                        $PortNames[$PortLink] = $Wwpn
                    }
                }
            }
        }
        $Name = Get-RfValue $Adapter 'Model', 'Name', 'Id'
        if ($Name -eq 'Network Adapter View') {
            # iDRAC uses this placeholder for adapters of other vendors; the PCIe device names the chip.
            $Device = Get-RfResource -Connection $Connection -Uri (Get-RfValue $Adapter 'Controllers.0.Links.PCIeDevices.0')
            $Name = Get-RfValue $Device 'Name'
            if (-not $Name) {
                $Name = Get-RfValue $Adapter 'Id'
            }
        }
        $Result.Add([PSCustomObject]@{
                Name = $Name
                Id = Get-RfValue $Adapter 'Id'
                Manufacturer = Get-RfValue $Adapter 'Manufacturer'
                Location = Get-RfValue $Adapter 'Controllers.0.Location.PartLocation.ServiceLabel', 'Location.PartLocation.ServiceLabel', 'Id'
                PartNumber = Get-RfValue $Adapter 'PartNumber'
                SerialNumber = Get-RfValue $Adapter 'SerialNumber'
                Firmware = Get-RfValue $Adapter 'Controllers.0.FirmwarePackageVersion'
                Health = Get-RfValue $Adapter 'Status.Health'
                State = Get-RfValue $Adapter 'Status.State'
                Ports = @($Ports | ForEach-Object { ConvertTo-RfPort -Port $_ -WorldWidePortName $PortNames[[string](Get-RfValue $_ '@odata.id')] })
            })
    }
    if ($Vendor -eq 'HPE') {
        # iLO 5 lists adapters without a Redfish capable firmware only in the HPE part. The names of both lists are
        # identical, so the entries are paired by name and a missing port list is taken from the HPE part.
        $Paired = New-Object -TypeName System.Collections.Generic.List[Object]
        foreach ($Base in @(Get-RfCollection -Connection $Connection -Uri (Get-RfValue $System 'Oem.Hpe.Links.NetworkAdapters'))) {
            $BaseName = Get-RfValue $Base 'Name'
            $Index = 0
            $BasePorts = @(@(Get-RfValue $Base 'PhysicalPorts') | Where-Object { $_ } | ForEach-Object {
                    $Index++
                    ConvertTo-RfPort -Port $_ -Number $Index
                })
            $Match = $Result | Where-Object { $_.Name -eq $BaseName -and -not $Paired.Contains($_) } | Select-Object -First 1
            if ($Match) {
                $Paired.Add($Match)
                if ($Match.Ports.Count -eq 0) {
                    $Match.Ports = $BasePorts
                }
                continue
            }
            $New = [PSCustomObject]@{
                Name = $BaseName
                Id = Get-RfValue $Base 'Id'
                Manufacturer = $null
                Location = Get-RfValue $Base 'Location', 'StructuredName'
                PartNumber = Get-RfValue $Base 'PartNumber'
                SerialNumber = Get-RfValue $Base 'SerialNumber'
                Firmware = Get-RfValue $Base 'Firmware.Current.VersionString'
                Health = Get-RfValue $Base 'Status.Health'
                State = Get-RfValue $Base 'Status.State'
                Ports = $BasePorts
            }
            $Result.Add($New)
            $Paired.Add($New)
        }
    }
    if ($Result.Count -eq 0) {
        # Older controllers such as iDRAC 8 offer no adapters, only the ports as interfaces of the system.
        $Groups = @(Get-RfCollection -Connection $Connection -Uri (Get-RfValue $System 'EthernetInterfaces')) |
            Group-Object -Property { ([string](Get-RfValue $_ 'Id')) -replace '(-\d+){1,2}$', '' }
        foreach ($Group in $Groups) {
            $Result.Add([PSCustomObject]@{
                    Name = $(if ($Group.Name -match '\D') { $Group.Name } else { Get-RfValue $Group.Group[0] 'Name', 'Id' })
                    Id = $Group.Name
                    Manufacturer = $null
                    Location = $Group.Name
                    PartNumber = $null
                    SerialNumber = $null
                    Firmware = $null
                    Health = Get-RfValue $Group.Group[0] 'Status.Health'
                    State = Get-RfValue $Group.Group[0] 'Status.State'
                    Ports = @($Group.Group | ForEach-Object { ConvertTo-RfPort -Port $_ })
                })
        }
    }
    $Result
}
