# Tests against trimmed captures of real servers (see Mockups\README.md). No network access is needed.
# The syntax works with Pester 4.10 and 5.

Describe 'Redfish data' {

    BeforeAll {
        $script:ModulePath = [System.IO.Path]::Combine((Split-Path -Path $PSScriptRoot -Parent), 'AsBuiltReport.DMTF.Redfish')
        $script:Mockups = Join-Path $PSScriptRoot 'Mockups'
        $script:Module = Import-Module (Join-Path $ModulePath 'AsBuiltReport.DMTF.Redfish.psd1') -Force -PassThru
        function script:Get-TestData {
            param ([String] $Name)
            & $script:Module {
                param ($Path)
                $Connection = Connect-RfService -Target $Path
                $System = @(Get-RfCollection -Connection $Connection -Uri $Connection.Root.Systems)[0]
                $Chassis = Get-RfResource -Connection $Connection -Uri $System.Links.Chassis[0]
                $Manager = Get-RfResource -Connection $Connection -Uri $System.Links.ManagedBy[0]
                [PSCustomObject]@{
                    Vendor = $Connection.Vendor
                    Storage = @(Get-RfStorage -Connection $Connection -System $System -Vendor $Connection.Vendor)
                    Network = @(Get-RfNetworkAdapter -Connection $Connection -Chassis $Chassis -System $System -Vendor $Connection.Vendor)
                    Power = Get-RfPower -Connection $Connection -Chassis $Chassis
                    Thermal = Get-RfThermal -Connection $Connection -Chassis $Chassis
                    License = @(Get-RfLicense -Connection $Connection -Manager $Manager -Vendor $Connection.Vendor)
                    Firmware = @(Get-RfFirmware -Connection $Connection -Vendor $Connection.Vendor)
                    Log = @(Get-RfLog -Connection $Connection -System $System -Manager $Manager)
                    Account = @(Get-RfAccount -Connection $Connection)
                    Directory = @(Get-RfDirectory -Connection $Connection)
                    ManagerNetwork = Get-RfManagerNetwork -Connection $Connection -Manager $Manager -Vendor $Connection.Vendor
                    Alerting = Get-RfAlerting -Connection $Connection -Manager $Manager -Vendor $Connection.Vendor
                    Security = Get-RfManagerSecurity -Connection $Connection -Manager $Manager -Vendor $Connection.Vendor
                    CachedAttributes = @($Connection.Cache.Values | Where-Object { Get-RfValue $_ 'Attributes' }).Count
                    Errors = @($Connection.Errors)
                }
            } (Join-Path $script:Mockups $Name)
        }
        $script:Hpe = Get-TestData 'HPE-iLO5'
        $script:Dell = Get-TestData 'Dell-iDRAC9'
        $script:Lenovo = Get-TestData 'Lenovo-XCC'
    }

    Context 'Vendor detection' {
        It 'detects HPE, Dell and Lenovo' {
            $Hpe.Vendor | Should -Be 'HPE'
            $Dell.Vendor | Should -Be 'Dell'
            $Lenovo.Vendor | Should -Be 'Lenovo'
        }
        It 'reads every resource without an error' {
            @($Hpe.Errors + $Dell.Errors + $Lenovo.Errors).Count | Should -Be 0
        }
    }

    Context 'Storage' {
        It 'reads Smart Array controllers from the HPE OEM part' {
            $Hpe.Storage.Count | Should -Be 1
            $Hpe.Storage[0].Name | Should -Be 'HPE Smart Array P408i-a SR Gen10'
            $Hpe.Storage[0].Drives.Count | Should -Be 4
            $Hpe.Storage[0].Volumes[0].Raid | Should -Be 'RAID 1'
            $Hpe.Storage[0].Volumes[0].Drives -join ',' | Should -Be '1I:3:4,1I:3:3'
        }
        It 'ignores endurance values outside the defined range' {
            $Hpe.Storage[0].Drives[0].LifeLeftPercent | Should -BeNullOrEmpty
        }
        It 'reads Dell controllers, drives and volumes' {
            $Raid = $Dell.Storage | Where-Object { $_.Name -like 'PERC*' }
            $Raid.Drives.Count | Should -Be 8
            ($Raid.Volumes | Where-Object { $_.Name -eq 'DATA_DISK' }).Raid | Should -Be 'RAID 5'
            ($Raid.Volumes | Where-Object { $_.Name -eq 'DATA_DISK' }).Drives.Count | Should -Be 6
        }
        It 'reads Lenovo NVMe and M.2 drives' {
            @($Lenovo.Storage | ForEach-Object { $_.Drives }).Count | Should -Be 6
        }
    }

    Context 'Network' {
        It 'adds adapters that iLO 5 lists in the OEM part only' {
            $Hpe.Network.Count | Should -Be 3
            ($Hpe.Network | Where-Object { $_.Name -like '*331i*' }).Ports.Count | Should -Be 4
        }
        It 'returns the LLDP neighbour' {
            @($Hpe.Network | ForEach-Object { $_.Ports } | Where-Object { $_.Neighbour }).Count | Should -Be 2
        }
        It 'returns the port name and not the node name of Fibre Channel ports' {
            $Ports = & $Module {
                $Base = '/redfish/v1/Chassis/1/NetworkAdapters'
                $Connection = [PSCustomObject]@{ Mode = 'Folder'; ExpandQuery = $null; Errors = @(); Cache = @{
                        $Base = '{"Members":[{"Id":"FC.Slot.1","Model":"HBA","Ports":{"@odata.id":"/P"},"NetworkDeviceFunctions":{"@odata.id":"/F"}}]}' | ConvertFrom-Json
                        '/P' = '{"Members":[{"@odata.id":"/P/1","Id":"FC.Slot.1-1","FibreChannel":{"AssociatedWorldWideNames":["20:00:00:00:00:00:00:01"]}}]}' | ConvertFrom-Json
                        '/F' = '{"Members":[{"Id":"FC.Slot.1-1","FibreChannel":{"WWPN":"21:00:00:00:00:00:00:01"},"Links":{"PhysicalNetworkPortAssignment":{"@odata.id":"/P/1"}}}]}' | ConvertFrom-Json
                    }
                }
                $Chassis = [PSCustomObject]@{ NetworkAdapters = $Base }
                (Get-RfNetworkAdapter -Connection $Connection -Chassis $Chassis -System ([PSCustomObject]@{}) -Vendor Dell).Ports
            }
            $Ports[0].Addresses | Should -Be '21:00:00:00:00:00:00:01'
        }
        It 'replaces the placeholder name of iDRAC' {
            @($Dell.Network | Where-Object { $_.Name -eq 'Network Adapter View' }).Count | Should -Be 0
        }
    }

    Context 'Power and cooling' {
        It 'returns two healthy power supplies per server' {
            foreach ($Data in $Hpe, $Dell, $Lenovo) {
                @($Data.Power.Supplies | Where-Object { $_.Health -eq 'OK' }).Count | Should -Be 2
            }
        }
        It 'maps the HPE thresholds to warning and critical' {
            $Inlet = $Hpe.Thermal.Temperatures | Where-Object { $_.Name -eq '01-Inlet Ambient' }
            $Inlet.Warning | Should -Be 42
            $Inlet.Critical | Should -Be 47
        }
        It 'leaves out sensors without a reading' {
            @($Hpe.Thermal.Temperatures | Where-Object { $null -eq $_.Reading }).Count | Should -Be 0
        }
    }

    Context 'Licenses, firmware and logs' {
        It 'names the license, but returns no key' {
            $Hpe.License[0].Name | Should -Be 'iLO Advanced'
            ($Dell.License | ForEach-Object { $_.Name }) -join ',' | Should -Match 'iDRAC9 Enterprise License'
            ($Hpe.License + $Dell.License + $Lenovo.License | ConvertTo-Json) | Should -Not -Match 'LicenseKey|Entitlement'
        }
        It 'leaves unknown release dates empty' {
            ($Dell.Firmware | Where-Object { $_.Name -eq 'System CPLD' }).ReleaseDate | Should -BeNullOrEmpty
            ($Dell.Firmware | Where-Object { $_.Name -eq 'BIOS' }).ReleaseDate | Should -Be '2024-05-16'
        }
        It 'leaves out audit and lifecycle logs' {
            @($Hpe.Log + $Dell.Log + $Lenovo.Log | Where-Object { $_.Name -match 'Audit|Lclog' }).Count | Should -Be 0
        }
    }

    Context 'Configuration of the management controller' {
        It 'returns accounts and leaves out empty slots' {
            $Hpe.Account.Count | Should -Be 2
            $Dell.Account.Count | Should -Be 2
            $Lenovo.Account.Count | Should -Be 3
            $Dell.Account[0].Role | Should -Be 'Administrator'
        }
        It 'returns network port and session timeout' {
            $Hpe.ManagerNetwork.PortMode | Should -Be 'Dedicated'
            $Dell.ManagerNetwork.PortMode | Should -Be 'Dedicated'
            $Dell.Security.SessionMinutes | Should -Be 30
        }
        It 'returns directory servers without unused entries' {
            ($Lenovo.Directory | Where-Object { $_.Type -eq 'LDAP' }).Servers | Should -Be '192.0.2.1:389'
        }
        It 'recognises outdated TLS versions' {
            $Hpe.Security.WeakTls | Should -Be $true
            $Dell.Security.WeakTls | Should -Be $false
        }
        It 'reads the HTTPS certificate' {
            $Hpe.Security.Certificate.ValidUntil | Should -Be '2039-06-17 11:33'
            $Dell.Security.Certificate.ValidUntil | Should -Be '2030-01-01 00:00'
        }
        It 'returns no community, no password hash and no webhook path' {
            foreach ($Data in $Hpe, $Dell, $Lenovo) {
                $Json = $Data.Account, $Data.Alerting, $Data.Security, $Data.ManagerNetwork, $Data.Directory | ConvertTo-Json -Depth 6
                $Json | Should -Not -Match 'DUMMY-(Community|Secret|Path)'
            }
            $Dell.Alerting.Snmp.CommunitySet | Should -Be $true
        }
        It 'removes the iDRAC attributes with the password hashes from the cache' {
            $Dell.CachedAttributes | Should -Be 0
        }
        It 'reads SNMP, e-mail and syslog destinations of iDRAC' {
            $Result = & $Module {
                $Read = {
                    param ($AlertEnable)
                    $Uri = '/M/Oem/Dell/DellAttributes/iDRAC.Embedded.1'
                    $Attributes = [PSCustomObject]@{
                        'IPMILan.1.AlertEnable' = $AlertEnable; 'SNMP.1.AgentEnable' = 'Enabled'; 'SNMP.1.SNMPProtocol' = 'All'; 'SNMP.1.AgentCommunity' = 'public'
                        'SNMPAlert.1.Destination' = '192.0.2.5'; 'SNMPAlert.1.State' = 'Enabled'; 'EmailAlert.1.Address' = 'ops@example.com'; 'EmailAlert.1.Enable' = 'Enabled'
                        'SysLog.1.Server1' = '192.0.2.6'; 'SysLog.1.Port' = 514; 'SysLog.1.SysLogEnable' = 'Enabled'
                    }
                    $Connection = [PSCustomObject]@{ Mode = 'Folder'; Location = '/none'; ExpandQuery = $null; RequestCount = 0; Errors = (New-Object -TypeName System.Collections.Generic.List[String]); Root = [PSCustomObject]@{}; Cache = @{ $Uri = [PSCustomObject]@{ Attributes = $Attributes } } }
                    $Manager = '{"@odata.id":"/M","Links":{"Oem":{"Dell":{"DellAttributes":[{"@odata.id":"/M/Oem/Dell/DellAttributes/iDRAC.Embedded.1"}]}}}}' | ConvertFrom-Json
                    Get-RfAlerting -Connection $Connection -Manager $Manager -Vendor Dell
                }
                & $Read 'Enabled'
                & $Read 'Disabled'
            }
            $Result[0].Snmp.CommunityDefault | Should -Be $true
            ($Result[0].Targets | ForEach-Object { '{0}={1}' -f $_.Type, $_.Destination }) -join ',' | Should -Be 'SnmpTrap=192.0.2.5,Email=ops@example.com,Syslog=192.0.2.6:514'
            @($Result[0].Targets | Where-Object { $_.Enabled }).Count | Should -Be 3
            # Without the global switch, iDRAC sends neither traps nor mails.
            @($Result[1].Targets | Where-Object { $_.Enabled }).Type | Should -Be 'Syslog'
        }
    }

    Context 'Target' {
        It 'rejects http for remote hosts and credentials in the URL' {
            { & $Module { ConvertFrom-RfTarget -Target 'http://ilo01.example.com' } } | Should -Throw
            { & $Module { ConvertFrom-RfTarget -Target 'https://user:secret@ilo01.example.com' } } | Should -Throw
        }
        It 'accepts host, port and IPv6' {
            (& $Module { ConvertFrom-RfTarget -Target 'ilo01.example.com' }).Location | Should -Be 'https://ilo01.example.com'
            (& $Module { ConvertFrom-RfTarget -Target '192.0.2.10:8443' }).Location | Should -Be 'https://192.0.2.10:8443'
            (& $Module { ConvertFrom-RfTarget -Target '2001:db8::10' }).Location | Should -Be 'https://[2001:db8::10]'
        }
    }

    Context 'Helper functions' {
        It 'decodes hexadecimal LLDP names and keeps MAC addresses' {
            & $Module { ConvertFrom-RfLldpText '54:65:6E:47:69:67:45:20:30:2F:34:34' } | Should -Be 'TenGigE 0/44'
            & $Module { ConvertFrom-RfLldpText '00:01:e8:d8:f1:b2' } | Should -Be '00:01:e8:d8:f1:b2'
        }
        It 'returns UTC and drops placeholder dates' {
            & $Module { ConvertTo-RfDateTime '2025-02-21T17:57:41-06:00' } | Should -Be '2025-02-21 23:57'
            & $Module { ConvertTo-RfDateTime '2034-9-26T07:40:00+00:00' } | Should -Be '2034-09-26 07:40'
            & $Module { ConvertTo-RfDateTime '0000-00-00T00:00:00Z' } | Should -BeNullOrEmpty
            & $Module { ConvertTo-RfDateTime '00:00:00Z' } | Should -BeNullOrEmpty
        }
        It 'names the ports of iDRAC adapters and interfaces' {
            (& $Module { ConvertTo-RfPort -Port ([PSCustomObject]@{ Id = 'NIC.Slot.4-2' }) }).Port | Should -Be '2'
            (& $Module { ConvertTo-RfPort -Port ([PSCustomObject]@{ Id = 'NIC.Integrated.1-3-1' }) }).Port | Should -Be '3'
        }
    }

}
