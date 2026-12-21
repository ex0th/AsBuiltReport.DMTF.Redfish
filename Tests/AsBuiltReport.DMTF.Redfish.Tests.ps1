# Tests against trimmed captures of real servers (see Mockups\README.md). No network access is needed.
# The syntax works with Pester 4.10 and 5.

Describe 'AsBuiltReport.DMTF.Redfish' {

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
            & $Module { ConvertTo-RfDateTime '0000-00-00T00:00:00Z' } | Should -BeNullOrEmpty
            & $Module { ConvertTo-RfDateTime '00:00:00Z' } | Should -BeNullOrEmpty
        }
        It 'names the ports of iDRAC adapters and interfaces' {
            (& $Module { ConvertTo-RfPort -Port ([PSCustomObject]@{ Id = 'NIC.Slot.4-2' }) }).Port | Should -Be '2'
            (& $Module { ConvertTo-RfPort -Port ([PSCustomObject]@{ Id = 'NIC.Integrated.1-3-1' }) }).Port | Should -Be '3'
        }
    }

    Context 'Language files' {
        It 'have the same keys in every language and all keys used by the functions' {
            $Base = Join-Path $ModulePath 'Language'
            $English = Import-LocalizedData -BaseDirectory $Base -UICulture 'en-US' -FileName 'DMTFRedfish.psd1'
            $German = Import-LocalizedData -BaseDirectory $Base -UICulture 'de-DE' -FileName 'DMTFRedfish.psd1'
            foreach ($Section in $English.Keys) {
                (@($German[$Section].Keys | Sort-Object) -join ',') | Should -Be (@($English[$Section].Keys | Sort-Object) -join ',')
            }
            foreach ($File in Get-ChildItem -Path (Join-Path $ModulePath 'Src') -Filter '*.ps1' -Recurse) {
                $Text = Get-Content -LiteralPath $File.FullName -Raw
                if ($Text -match '\$LocalizedData = \$reportTranslate\.(\w+)') {
                    $Section = $Matches[1]
                    foreach ($Key in [regex]::Matches($Text, '\$LocalizedData\.(\w+)') | ForEach-Object { $_.Groups[1].Value } | Select-Object -Unique) {
                        $English[$Section].Keys -contains $Key | Should -BeTrue -Because "$($File.Name) uses $Section.$Key"
                    }
                }
            }
        }
    }
}
