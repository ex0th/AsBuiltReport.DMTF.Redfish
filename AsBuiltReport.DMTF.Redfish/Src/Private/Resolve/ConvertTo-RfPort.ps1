function ConvertTo-RfPort {
    <#
    .SYNOPSIS
        Converts a Port, NetworkPort or HPE PhysicalPort resource to one format.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [Object] $Port,
        [Int] $Number,
        # World wide port name from the device function, see Get-RfNetworkAdapter.
        [String] $WorldWidePortName
    )

    $Link = switch -Regex ([string](Get-RfValue $Port 'LinkStatus')) {
        '^(Link)?Up$' { 'Up' }
        '^(Link|No)?(Down|Link)$' { 'Down' }
        default { $null }
    }
    $Gbps = Get-RfValue $Port 'CurrentSpeedGbps'
    if ($null -eq $Gbps) {
        $Mbps = Get-RfValue $Port 'CurrentLinkSpeedMbps', 'SpeedMbps'
        $Gbps = $(if ($Mbps) { [double]$Mbps / 1000 })
    }
    $Macs = @(Get-RfValue $Port 'Ethernet.AssociatedMACAddresses', 'AssociatedNetworkAddresses', 'MacAddress', 'MACAddress')
    $Wwn = $(if ($WorldWidePortName) { $WorldWidePortName } else { Get-RfValue $Port 'FibreChannel.AssociatedWorldWideNames' })
    if ($Wwn) {
        $Macs = @($Wwn)
    }
    # Dell port names end with the port number, e.g. NIC.Slot.4-1 = port 1.
    $Label = Get-RfValue $Port 'PortId', 'PhysicalPortNumber', 'Oem.Hpe.PortNumber'
    if ([string](Get-RfValue $Port 'Id') -match '^(NIC|FC|InfiniBand)\.[^-]+-(\d+)') {
        $Label = $Matches[2]
    }
    if (-not $Label) {
        $Label = $(if ($Number) { $Number } else { Get-RfValue $Port 'Id', 'Name' })
    }
    [PSCustomObject]@{
        Port = [string]$Label
        Link = $Link
        SpeedGbps = $(if ($Gbps -and [double]$Gbps -gt 0) { [double]$Gbps })
        Addresses = @($Macs | Where-Object { $_ })
        Neighbour = $(foreach ($Path in 'Ethernet.LLDPReceive.SystemName', 'Ethernet.LLDPReceive.ChassisId') {
                $Value = ConvertFrom-RfLldpText (Get-RfValue $Port $Path)
                if ($Value) {
                    $Value
                    break
                }
            })
        NeighbourPort = ConvertFrom-RfLldpText (Get-RfValue $Port 'Ethernet.LLDPReceive.PortId')
        Health = Get-RfValue $Port 'Status.Health'
    }
}
