function Get-AbrRfManager {
    <#
    .SYNOPSIS
        Used by As Built Report to document the management controller, its network, services and licenses.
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
        $LocalizedData = $reportTranslate.GetAbrRfManager
        Write-PScriboMessage ($LocalizedData.InfoLevel -f $InfoLevel.Manager)
    }

    process {
        try {
            if ([int]$InfoLevel.Manager -lt 1) {
                return
            }
            Write-PScriboMessage ($LocalizedData.Collecting -f $RfObjectName)

            if (-not $RfManager) {
                return
            }
            $Protocol = Get-RfResource -Connection $RfConnection -Uri (Get-RfValue $RfManager 'NetworkProtocol')
            $HpeTime = Get-RfResource -Connection $RfConnection -Uri (Get-RfValue $RfManager 'Oem.Hpe.Links.DateTimeService')
            $NtpServers = @(@(Get-RfValue $Protocol 'NTP.NTPServers') + @(Get-RfValue $HpeTime 'StaticNTPServers', 'NTPServers') | Where-Object { $_ -and $_ -ne '0.0.0.0' } | Select-Object -Unique)
            $NtpEnabled = Get-RfValue $Protocol 'NTP.ProtocolEnabled'
            $Model = Get-RfValue $RfManager 'Model', 'Name'
            if ($RfVendor -eq 'Dell' -and $Model -match '^(\d+)G\b') {
                # iDRAC reports the server generation only.
                $Generation = switch ([int]$Matches[1]) {
                    12 { 'iDRAC7' }
                    13 { 'iDRAC8' }
                    { $_ -in 14, 15, 16 } { 'iDRAC9' }
                    17 { 'iDRAC10' }
                    default { 'iDRAC' }
                }
                $Model = "$Generation ($Model)"
            }
            $Obj = [PSCustomObject][ordered]@{
                $LocalizedData.Address = $RfConnection.Name
                $LocalizedData.HostName = ConvertTo-RfText (Get-RfValue $Protocol 'FQDN', 'HostName')
                $LocalizedData.Model = ConvertTo-RfText $Model
                $LocalizedData.Firmware = ConvertTo-RfText (Get-RfValue $RfManager 'FirmwareVersion')
                $LocalizedData.RedfishVersion = ConvertTo-RfText (Get-RfValue $RfConnection.Root 'RedfishVersion')
                $LocalizedData.NtpServers = $(if ($NtpEnabled -eq $false) { ConvertTo-RfText 'Disabled' -Label } else { ConvertTo-RfText $NtpServers })
                $LocalizedData.Status = ConvertTo-RfStatus ([PSCustomObject]@{ Health = Get-RfValue $RfManager 'Status.Health'; State = Get-RfValue $RfManager 'Status.State' })
            }

            $InterfaceObj = @(foreach ($Interface in @(Get-RfCollection -Connection $RfConnection -Uri (Get-RfValue $RfManager 'EthernetInterfaces'))) {
                    # Disabled interfaces, e.g. the unused shared port, are listed from level 2.
                    if ([int]$InfoLevel.Manager -lt 2 -and ((Get-RfValue $Interface 'InterfaceEnabled') -eq $false -or (Get-RfValue $Interface 'Status.State') -eq 'Disabled')) {
                        continue
                    }
                    $IPv4 = @(Get-RfValue $Interface 'IPv4Addresses' | Where-Object { $_ -and (Get-RfValue $_ 'Address') }) | Select-Object -First 1
                    $Vlan = $(if ((Get-RfValue $Interface 'VLAN.VLANEnable') -eq $true) { Get-RfValue $Interface 'VLAN.VLANId' })
                    [PSCustomObject][ordered]@{
                        $LocalizedData.Interface = ConvertTo-RfText (Get-RfValue $Interface 'Name', 'Id')
                        $LocalizedData.MacAddress = ConvertTo-RfText (Get-RfValue $Interface 'MACAddress', 'PermanentMACAddress')
                        $LocalizedData.IPv4 = ConvertTo-RfText (Get-RfValue $IPv4 'Address')
                        $LocalizedData.SubnetMask = ConvertTo-RfText (Get-RfValue $IPv4 'SubnetMask')
                        $LocalizedData.Gateway = ConvertTo-RfText (Get-RfValue $IPv4 'Gateway')
                        $LocalizedData.Origin = ConvertTo-RfText (Get-RfValue $IPv4 'AddressOrigin') -Label
                        $LocalizedData.Vlan = ConvertTo-RfText $Vlan
                        $LocalizedData.Dns = ConvertTo-RfText @(Get-RfValue $Interface 'NameServers' | Where-Object { $_ -notin '0.0.0.0', '::', '' } | Select-Object -Unique)
                    }
                })

            $ServiceObj = @(foreach ($Name in 'HTTP', 'HTTPS', 'SSH', 'Telnet', 'IPMI', 'SNMP', 'KVMIP', 'VirtualMedia', 'RFB', 'SSDP') {
                    $Service = Get-RfValue $Protocol $Name
                    if ($Service -and $null -ne (Get-RfValue $Service 'ProtocolEnabled')) {
                        [PSCustomObject][ordered]@{
                            $LocalizedData.Service = $Name
                            $LocalizedData.Enabled = ConvertTo-RfText ([bool]$Service.ProtocolEnabled)
                            $LocalizedData.Port = ConvertTo-RfText (Get-RfValue $Service 'Port')
                        }
                    }
                })
            $Licenses = @(Get-RfLicense -Connection $RfConnection -Manager $RfManager -Vendor $RfVendor)
            $LicenseObj = @(foreach ($License in $Licenses) {
                    [PSCustomObject][ordered]@{
                        $LocalizedData.License = ConvertTo-RfText $License.Name
                        $LocalizedData.LicenseType = ConvertTo-RfText $License.Type -Label
                        $LocalizedData.Expiration = $(if ($License.Expiration) { $License.Expiration.Substring(0, 10) } else { '--' })
                    }
                })

            $ServiceFindings = @(
                if ($Healthcheck.Manager.InsecureServices) {
                    # Telnet is unencrypted, IPMI over LAN hands out password hashes by design (CVE-2013-4786).
                    $Insecure = @('Telnet', 'IPMI' | Where-Object { (Get-RfValue $Protocol "$_.ProtocolEnabled") -eq $true })
                    if ($Insecure.Count -gt 0) {
                        $ServiceObj | Where-Object { $Insecure -contains $_.$($LocalizedData.Service) } | Set-Style -Style Warning -Property $LocalizedData.Enabled
                        New-RfFinding -Finding ($LocalizedData.ServiceFinding -f ($Insecure -join ', ')) -Recommendation $LocalizedData.ServiceBP
                    }
                }
            )
            $LicenseFindings = @(
                if ($Healthcheck.Manager.LicenseExpiration) {
                    for ($Index = 0; $Index -lt $Licenses.Count; $Index++) {
                        if (-not $Licenses[$Index].Expiration) {
                            continue
                        }
                        $Expires = [DateTime]::ParseExact($Licenses[$Index].Expiration, 'yyyy-MM-dd HH:mm', [System.Globalization.CultureInfo]::InvariantCulture)
                        $Days = [math]::Floor(($Expires - [DateTime]::UtcNow).TotalDays)
                        if ($Days -lt 60) {
                            $LicenseObj[$Index] | Set-Style -Style Warning -Property $LocalizedData.Expiration
                            $Text = $(if ($Days -lt 0) { $LocalizedData.LicenseExpired } else { $LocalizedData.LicenseExpiring })
                            New-RfFinding -Finding ($Text -f (ConvertTo-RfText $Licenses[$Index].Name), $Licenses[$Index].Expiration.Substring(0, 10)) -Recommendation $LocalizedData.LicenseBP
                        }
                    }
                }
            )

            Section -Style Heading2 $LocalizedData.Heading {
                Paragraph ($LocalizedData.Paragraph -f $RfObjectName)
                BlankLine
                Write-RfTable -InputObject $Obj -Title $LocalizedData.Heading -List -ColumnWidths 40, 60
                if ($InterfaceObj.Count -gt 0) {
                    Section -Style Heading3 $LocalizedData.HeadingInterfaces {
                        Write-RfTable -InputObject $InterfaceObj -Title $LocalizedData.HeadingInterfaces -ColumnWidths 16, 15, 13, 13, 13, 9, 7, 14
                    }
                }
                if ($ServiceObj.Count -gt 0) {
                    Section -Style Heading3 $LocalizedData.HeadingServices {
                        Write-RfTable -InputObject $ServiceObj -Title $LocalizedData.HeadingServices -ColumnWidths 40, 30, 30
                        Write-RfHealthCheck -Area $LocalizedData.HeadingServices -Finding $ServiceFindings
                    }
                }
                if ($LicenseObj.Count -gt 0) {
                    Section -Style Heading3 $LocalizedData.HeadingLicenses {
                        Write-RfTable -InputObject $LicenseObj -Title $LocalizedData.HeadingLicenses -ColumnWidths 60, 20, 20
                        Write-RfHealthCheck -Area $LocalizedData.HeadingLicenses -Finding $LicenseFindings
                    }
                }
            }
        } catch {
            Write-PScriboMessage -IsWarning ($LocalizedData.ErrorMessage -f $RfObjectName, $_.Exception.Message)
        }
    }

    end {}
}
