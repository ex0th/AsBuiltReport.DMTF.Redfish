function Get-RfManagerNetwork {
    <#
    .SYNOPSIS
        Returns the network settings of the management controller beyond the IPv4 address.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [Object] $Connection,
        [AllowNull()] [Object] $Manager,
        [String] $Vendor = 'Other'
    )

    $Interfaces = @(Get-RfCollection -Connection $Connection -Uri (Get-RfValue $Manager 'EthernetInterfaces') | Where-Object { (Get-RfValue $_ 'InterfaceEnabled') -ne $false -and (Get-RfValue $_ 'Status.State') -ne 'Disabled' })
    # Prefer the interface with an address, some controllers also list the internal USB interface.
    $Interface = @($Interfaces | Where-Object { (Get-RfValue $_ 'IPv4Addresses.0.Address') -notin $null, '0.0.0.0' -and (Get-RfValue $_ 'IPv4Addresses.0.Address') -notlike '169.254.*' })[0]
    if (-not $Interface) {
        $Interface = $Interfaces[0]
    }
    $FullDuplex = Get-RfValue $Interface 'FullDuplex'
    # A missing value stays null with [string], the string expansion returns an empty text.
    $Fqdn = "$(Get-RfValue $Interface 'FQDN')"
    $Result = [PSCustomObject]@{
        PortMode = $null
        SpeedMbps = Get-RfValue $Interface 'SpeedMbps'
        Duplex = $(if ($null -ne $FullDuplex) { $(if ($FullDuplex) { 'Full' } else { 'Half' }) })
        Mtu = Get-RfValue $Interface 'MTUSize'
        Domain = $(if ($Fqdn.Contains('.')) { $Fqdn.Substring($Fqdn.IndexOf('.') + 1) })
        DnsRegistration = $null
        IPv6 = @(Get-RfValue $Interface 'IPv6Addresses' | ForEach-Object {
                $Address = Get-RfValue $_ 'Address'
                if ($Address -and $Address -ne '::') {
                    '{0}/{1}' -f $Address, (Get-RfValue $_ 'PrefixLength')
                }
            } | Select-Object -Unique)
        IPv6Gateway = Get-RfValue $Interface 'IPv6DefaultGateway' | Where-Object { $_ -ne '::' }
        Switch = $null
        SwitchPort = $null
        TimeZone = Get-RfValue $Manager 'TimeZoneName', 'DateTimeLocalOffset'
    }
    if ($Vendor -eq 'Dell') {
        $Attribute = Get-RfDellAttribute -Connection $Connection -Manager $Manager
        $Result.PortMode = @($Attribute['CurrentNIC.1.ActiveNIC'], $Attribute['NIC.1.ActiveNIC'], $Attribute['NIC.1.Selection'] | Where-Object { $_ })[0]
        if (-not $Result.Domain) {
            $Result.Domain = @($Attribute['CurrentNIC.1.DNSDomainName'], $Attribute['NIC.1.DNSDomainName'] | Where-Object { $_ })[0]
        }
        if ($Attribute['NIC.1.DNSRegister']) {
            $Result.DnsRegistration = $Attribute['NIC.1.DNSRegister'] -eq 'Enabled'
        }
        if ($Attribute['NIC.1.SwitchConnection'] -notmatch '^(Not Available|No Link|Not Supported)?$') {
            $Result.Switch = ConvertFrom-RfLldpText $Attribute['NIC.1.SwitchConnection']
            $Result.SwitchPort = ConvertFrom-RfLldpText $Attribute['NIC.1.SwitchPortConnection']
        }
        if ($Attribute['Time.1.Timezone']) {
            $Result.TimeZone = $Attribute['Time.1.Timezone']
        }
    } elseif ($Vendor -eq 'HPE') {
        $Time = Get-RfResource -Connection $Connection -Uri (Get-RfValue $Manager 'Oem.Hpe.Links.DateTimeService')
        $Zone = Get-RfValue $Time 'TimeZone.Name'
        if ($Zone) {
            $Result.TimeZone = $Zone
        }
        $Type = Get-RfValue $Interface 'Oem.Hpe.InterfaceType'
        if ($Type) {
            $Result.PortMode = $Type
        }
    }
    $Result
}
