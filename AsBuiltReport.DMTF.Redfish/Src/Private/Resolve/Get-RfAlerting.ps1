function Get-RfAlerting {
    <#
    .SYNOPSIS
        Returns SNMP settings, SMTP server and alert destinations of the management controller.
    .DESCRIPTION
        SNMP communities, keys and passwords are never returned. For the community, the result only says whether one
        is set and whether it is a default value. Destinations are shortened to scheme and host, because the path of
        a webhook can contain an access token.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [Object] $Connection,
        [AllowNull()] [Object] $Manager,
        [String] $Vendor = 'Other'
    )

    $Protocol = Get-RfResource -Connection $Connection -Uri (Get-RfValue $Manager 'NetworkProtocol')
    $EventService = Get-RfResource -Connection $Connection -Uri (Get-RfValue $Connection.Root 'EventService')
    $Standard = Get-RfValue $Protocol 'SNMP'
    $Communities = @(Get-RfValue $Standard 'CommunityStrings' | ForEach-Object { Get-RfValue $_ 'CommunityString' })
    $Snmp = [PSCustomObject]@{
        Enabled = Get-RfValue $Standard 'ProtocolEnabled'
        Versions = @('SNMPv1', 'SNMPv2c', 'SNMPv3' | Where-Object { (Get-RfValue $Standard "Enable$_") -eq $true })
        Port = Get-RfValue $Standard 'Port'
        TrapPort = Get-RfValue $Standard 'TrapPort'
        TrapFormat = $null
        CommunitySet = $null
        CommunityDefault = $false
        Users = @()
        Contact = $null
        Location = $null
    }
    $Smtp = $null
    $StandardSmtp = Get-RfValue $EventService 'SMTP'
    if ($StandardSmtp) {
        $Smtp = [PSCustomObject]@{
            Enabled = Get-RfValue $StandardSmtp 'ServiceEnabled'
            Server = Get-RfValue $StandardSmtp 'ServerAddress'
            Port = Get-RfValue $StandardSmtp 'Port'
            Encryption = Get-RfValue $StandardSmtp 'ConnectionProtocol'
            Authentication = Get-RfValue $StandardSmtp 'Authentication'
            Sender = Get-RfValue $StandardSmtp 'FromAddress'
        }
    }
    $Targets = New-Object -TypeName System.Collections.Generic.List[Object]
    $Add = {
        param ($Type, $Destination, $Enabled)
        if ($Destination -and $Destination -notin '0.0.0.0', '::') {
            $Known = $Targets | Where-Object { $_.Type -eq $Type -and $_.Destination -eq $Destination } | Select-Object -First 1
            if (-not $Known) {
                $Targets.Add([PSCustomObject]@{ Type = $Type; Destination = [string]$Destination; Enabled = [bool]$Enabled })
            }
        }
    }
    $AlertsEnabled = $null

    switch ($Vendor) {
        'Dell' {
            $Attribute = Get-RfDellAttribute -Connection $Connection -Manager $Manager
            if ($Attribute.Count -eq 0) {
                break
            }
            $AlertsEnabled = $Attribute['IPMILan.1.AlertEnable'] -eq 'Enabled'
            if ($Attribute['SNMP.1.AgentEnable']) {
                $Snmp.Enabled = $Attribute['SNMP.1.AgentEnable'] -eq 'Enabled'
            }
            $Snmp.Versions = $(if ($Attribute['SNMP.1.SNMPProtocol'] -eq 'All') { @('SNMPv1', 'SNMPv2c', 'SNMPv3') } else { @($Attribute['SNMP.1.SNMPProtocol']) })
            $Snmp.Port = $Attribute['SNMP.1.DiscoveryPort']
            $Snmp.TrapPort = $Attribute['SNMP.1.AlertPort']
            $Snmp.TrapFormat = $Attribute['SNMP.1.TrapFormat']
            $Snmp.CommunitySet = $Attribute['CommunitySet']
            $Snmp.CommunityDefault = $Attribute['CommunityDefault']
            foreach ($Index in 1..16) {
                if ($Attribute["Users.$Index.UserName"] -and $Attribute["Users.$Index.Enable"] -eq 'Enabled' -and $Attribute["Users.$Index.ProtocolEnable"] -eq 'Enabled') {
                    $Snmp.Users += $Attribute["Users.$Index.UserName"]
                }
            }
            # iDRAC sends traps and mails only if alerts are enabled globally.
            foreach ($Index in 1..8) {
                & $Add 'SnmpTrap' $Attribute["SNMPAlert.$Index.Destination"] ($AlertsEnabled -and $Attribute["SNMPAlert.$Index.State"] -eq 'Enabled')
            }
            foreach ($Index in 1..8) {
                & $Add 'Email' $Attribute["EmailAlert.$Index.Address"] ($AlertsEnabled -and $Attribute["EmailAlert.$Index.Enable"] -eq 'Enabled')
            }
            foreach ($Index in 1..3) {
                if ($Attribute["SysLog.1.Server$Index"]) {
                    & $Add 'Syslog' ('{0}:{1}' -f $Attribute["SysLog.1.Server$Index"], $Attribute['SysLog.1.Port']) ($Attribute['SysLog.1.SysLogEnable'] -eq 'Enabled')
                }
            }
            if ($Attribute['SysLog.1.secureserver1']) {
                & $Add 'Syslog' ('{0}:{1}' -f $Attribute['SysLog.1.secureserver1'], $Attribute['SysLog.1.secureport']) ($Attribute['SysLog.1.securesyslogenable'] -eq 'Enabled')
            }
        }
        'HPE' {
            $Oem = Get-RfValue $Protocol 'Oem.Hpe'
            $Service = Get-RfResource -Connection $Connection -Uri (Get-RfValue $Oem 'Links.SNMPService')
            if ($Service) {
                $Snmp.Versions = @(
                    if ((Get-RfValue $Service 'SNMPv1RequestsEnabled', 'SNMPv1Enabled') -eq $true) { 'SNMPv1' }
                    if ((Get-RfValue $Service 'SNMPv3RequestsEnabled') -eq $true) { 'SNMPv3' }
                )
                $Communities = @(Get-RfValue $Service 'ReadCommunities')
                $Snmp.CommunitySet = @($Communities | Where-Object { $_ }).Count -gt 0
                $Snmp.Contact = Get-RfValue $Service 'Contact'
                $Snmp.Location = Get-RfValue $Service 'Location'
                $Snmp.Users = @(Get-RfCollection -Connection $Connection -Uri (Get-RfValue $Service 'SNMPUsers') | ForEach-Object { Get-RfValue $_ 'SecurityName' } | Where-Object { $_ })
                $TrapsEnabled = (Get-RfValue $Service 'AlertsEnabled') -eq $true
                foreach ($Destination in @(Get-RfCollection -Connection $Connection -Uri (Get-RfValue $Service 'SNMPAlertDestinations') | ForEach-Object { Get-RfValue $_ 'AlertDestination' }) + @(Get-RfValue $Service 'AlertDestinations')) {
                    & $Add 'SnmpTrap' $Destination $TrapsEnabled
                }
            }
            if ($Oem) {
                $Snmp.TrapPort = Get-RfValue $Oem 'SNMPTrapPort'
                $Smtp = [PSCustomObject]@{
                    Enabled = Get-RfValue $Oem 'AlertMailEnabled'
                    Server = Get-RfValue $Oem 'AlertMailSMTPServer'
                    Port = Get-RfValue $Oem 'AlertMailSMTPPort'
                    Encryption = $(if ((Get-RfValue $Oem 'AlertMailSMTPSecureEnabled') -eq $true) { 'TLS' } else { 'None' })
                    Authentication = $(if ((Get-RfValue $Oem 'AlertMailSMTPAuthEnabled') -eq $true) { 'Login' } else { 'None' })
                    Sender = Get-RfValue $Oem 'AlertMailSenderDomain'
                }
                foreach ($Address in "$(Get-RfValue $Oem 'AlertMailEmail')".Split(';,')) {
                    & $Add 'Email' $Address.Trim() (Get-RfValue $Oem 'AlertMailEnabled')
                }
                foreach ($Server in "$(Get-RfValue $Oem 'RemoteSyslogServer')".Split(';,')) {
                    if ($Server.Trim()) {
                        & $Add 'Syslog' ('{0}:{1}' -f $Server.Trim(), (Get-RfValue $Oem 'RemoteSyslogPort')) (Get-RfValue $Oem 'RemoteSyslogEnabled')
                    }
                }
            }
        }
        'Lenovo' {
            $Service = Get-RfResource -Connection $Connection -Uri (Get-RfValue $Protocol 'Oem.Lenovo.SNMP')
            if ($Service) {
                $Snmp.Enabled = Get-RfValue $Service 'SNMPv3Agent.ProtocolEnabled'
                $Snmp.TrapPort = Get-RfValue $Service 'SNMPTraps.Port'
                $Snmp.Contact = Get-RfValue $Service 'SNMPv3Agent.ContactPerson'
                $Snmp.Location = Get-RfValue $Service 'SNMPv3Agent.Location'
                $Communities = @(Get-RfValue $Service 'CommunityNames')
                $TrapsEnabled = (Get-RfValue $Service 'SNMPTraps.ProtocolEnabled') -eq $true
                foreach ($Destination in @(Get-RfValue $Service 'SNMPTraps.Targets' | ForEach-Object { Get-RfValue $_ 'Addresses' })) {
                    & $Add 'SnmpTrap' $Destination $TrapsEnabled
                }
            }
        }
    }
    if ($null -eq $Snmp.CommunitySet -and @($Communities | Where-Object { $_ }).Count -gt 0) {
        $Snmp.CommunitySet = $true
    }
    if (@($Communities | Where-Object { $_ -in 'public', 'private' }).Count -gt 0) {
        $Snmp.CommunityDefault = $true
    }

    foreach ($Subscription in @(Get-RfCollection -Connection $Connection -Uri (Get-RfValue $EventService 'Subscriptions'))) {
        $Destination = [string](Get-RfValue $Subscription 'Destination')
        if (-not $Destination) {
            continue
        }
        $Kind = '{0} {1}' -f (Get-RfValue $Subscription 'SubscriptionType'), (Get-RfValue $Subscription 'Protocol')
        $Type = switch -Regex ($Kind) {
            'SNMP' { 'SnmpTrap'; break }
            'SMTP' { 'Email'; break }
            'Syslog' { 'Syslog'; break }
            default { $(if ((Get-RfValue $Subscription 'EventFormatType') -eq 'MetricReport') { 'Telemetry' } else { 'RedfishEvent' }) }
        }
        $Parsed = $null
        $Destination = $Destination -replace '^mailto:', ''
        if ($Destination -match '://' -and [System.Uri]::TryCreate($Destination, [System.UriKind]::Absolute, [ref]$Parsed)) {
            $Destination = $(if ($Type -eq 'SnmpTrap') { $Parsed.Host.Trim('[', ']') } else { $Parsed.GetComponents([System.UriComponents]'Scheme, Host, Port', [System.UriFormat]::UriEscaped) })
        }
        & $Add $Type $Destination ((Get-RfValue $Subscription 'Status.State') -ne 'Disabled')
    }

    if ($Smtp -and $Smtp.Server -eq '0.0.0.0') {
        $Smtp.Server = $null
    }
    [PSCustomObject]@{ Snmp = $Snmp; Smtp = $Smtp; Targets = $Targets.ToArray(); AlertsEnabled = $AlertsEnabled }
}
