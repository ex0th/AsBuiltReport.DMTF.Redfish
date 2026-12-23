function Get-RfDellAttribute {
    <#
    .SYNOPSIS
        Returns the iDRAC attributes that the report documents.
    .DESCRIPTION
        The attribute resource also holds password hashes, SNMP keys and the SNMP community in clear text. Only the
        attributes listed here are returned, and the complete resource is removed from the cache at once. The
        community is replaced by the information whether it is set and whether it is a default value.
    #>
    [CmdletBinding()]
    [OutputType([Hashtable])]
    param (
        [Parameter(Mandatory)] [Object] $Connection,
        [AllowNull()] [Object] $Manager
    )

    $Allowed = '^(' + (@(
            'NIC\.1\.(ActiveNIC|Selection|Speed|Duplex|MTU|DNSDomainName|DNSRegister|SwitchConnection|SwitchPortConnection)'
            'CurrentNIC\.1\.(ActiveNIC|DNSDomainName)'
            'Time\.1\.Timezone'
            'IPMILan\.1\.AlertEnable'
            'SNMP\.1\.(AgentEnable|SNMPProtocol|DiscoveryPort|AlertPort|TrapFormat)'
            'SNMPAlert\.\d+\.(Destination|State)'
            'EmailAlert\.\d+\.(Address|Enable)'
            'SysLog\.1\.(SysLogEnable|Port|Server\d|securesyslogenable|secureport|secureserver1)'
            'Users\.\d+\.(UserName|Enable|ProtocolEnable)'
            'WebServer\.1\.(TLSProtocol|Timeout)'
            'IPBlocking\.1\.(BlockEnable|FailCount|PenaltyTime)'
            'Security\.1\.(FIPSMode|PasswordMinimumLength)'
            'Lockdown\.1\.SystemLockdown'
        ) -join '|') + ')$'

    $ManagerUri = Get-RfValue $Manager '@odata.id'
    if (-not $ManagerUri) {
        return @{}
    }
    $Uri = @(Get-RfValue $Manager 'Links.Oem.Dell.DellAttributes' | ForEach-Object { Get-RfValue $_ '@odata.id' } | Where-Object { $_ -like '*/iDRAC.Embedded*' })[0]
    if (-not $Uri) {
        # Older firmware has one attribute resource below the manager.
        $Uri = "$ManagerUri/Attributes"
    }
    $CacheKey = "RfDellAttribute $Uri"
    if ($Connection.Cache.ContainsKey($CacheKey)) {
        return $Connection.Cache[$CacheKey]
    }

    $Result = @{}
    $Attributes = Get-RfValue (Get-RfResource -Connection $Connection -Uri $Uri) 'Attributes'
    $Connection.Cache.Remove([string]$Uri)
    if ($Attributes) {
        foreach ($Property in $Attributes.PSObject.Properties) {
            if ($Property.Name -match $Allowed) {
                $Result[$Property.Name] = $Property.Value
            } elseif ($Property.Name -eq 'SNMP.1.AgentCommunity') {
                $Result['CommunitySet'] = -not [string]::IsNullOrEmpty([string]$Property.Value)
                $Result['CommunityDefault'] = [string]$Property.Value -in 'public', 'private'
            }
        }
    }
    $Connection.Cache[$CacheKey] = $Result
    $Result
}
