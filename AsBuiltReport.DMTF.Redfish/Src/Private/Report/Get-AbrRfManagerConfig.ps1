function Get-AbrRfManagerConfig {
    <#
    .SYNOPSIS
        Used by As Built Report to document the configuration of the management controller: network, users, directory, SNMP, e-mail, alerts and security.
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
        $LocalizedData = $reportTranslate.GetAbrRfManagerConfig
        Write-PScriboMessage ($LocalizedData.InfoLevel -f $InfoLevel.ManagerConfig)
    }

    process {
        try {
            if ([int]$InfoLevel.ManagerConfig -lt 1) {
                return
            }
            Write-PScriboMessage ($LocalizedData.Collecting -f $RfObjectName)

            if (-not $RfManager) {
                return
            }
            $Common = @{ Connection = $RfConnection; Manager = $RfManager; Vendor = $RfVendor }
            $Network = Get-RfManagerNetwork @Common
            $Accounts = @(Get-RfAccount -Connection $RfConnection)
            $Directories = @(Get-RfDirectory -Connection $RfConnection)
            $Alerting = Get-RfAlerting @Common
            $Security = Get-RfManagerSecurity @Common

            # Settings that the controller does not report are left out.
            $NewList = {
                param ($Rows)
                $List = [ordered]@{}
                foreach ($Row in $Rows) {
                    $Text = $(if ($Row[1] -is [bool] -or $Row.Count -lt 3) { ConvertTo-RfText $Row[1] } else { ConvertTo-RfText $Row[1] -Label })
                    if ($Text -ne '--') {
                        $List[$Row[0]] = $Text
                    }
                }
                if ($List.Count -gt 0) {
                    [PSCustomObject]$List
                }
            }

            $NetworkObj = & $NewList @(
                , @($LocalizedData.PortMode, $Network.PortMode, 'Label')
                , @($LocalizedData.Speed, $(if ($Network.SpeedMbps) { (@("$($Network.SpeedMbps) Mbit/s", $(if ($Network.Duplex) { $LocalizedData["Duplex$($Network.Duplex)"] })) | Where-Object { $_ }) -join ', ' }))
                , @($LocalizedData.Mtu, $Network.Mtu)
                , @($LocalizedData.Domain, $Network.Domain)
                , @($LocalizedData.DnsRegistration, $Network.DnsRegistration)
                , @($LocalizedData.IPv6, $Network.IPv6)
                , @($LocalizedData.IPv6Gateway, $Network.IPv6Gateway)
                , @($LocalizedData.Switch, $Network.Switch)
                , @($LocalizedData.SwitchPort, $Network.SwitchPort)
                , @($LocalizedData.TimeZone, $Network.TimeZone)
            )
            $AccountObj = @(foreach ($Account in $Accounts) {
                    [PSCustomObject][ordered]@{
                        $LocalizedData.Id = ConvertTo-RfText $Account.Id
                        $LocalizedData.User = ConvertTo-RfText $Account.Name
                        $LocalizedData.Role = ConvertTo-RfText $Account.Role -Label
                        $LocalizedData.Enabled = ConvertTo-RfText $Account.Enabled
                        $LocalizedData.Locked = ConvertTo-RfText $Account.Locked
                        $LocalizedData.PasswordExpiration = ConvertTo-RfText $Account.PasswordExpiration
                    }
                })
            $DirectoryObj = @(foreach ($Directory in $Directories) {
                    [PSCustomObject][ordered]@{
                        $LocalizedData.DirectoryType = $Directory.Type
                        $LocalizedData.Enabled = ConvertTo-RfText $Directory.Enabled
                        $LocalizedData.Servers = ConvertTo-RfText $Directory.Servers
                        $LocalizedData.BaseDn = ConvertTo-RfText $Directory.BaseDn
                    }
                })
            $GroupObj = @(foreach ($Directory in $Directories) {
                    foreach ($Group in $Directory.Groups) {
                        [PSCustomObject][ordered]@{
                            $LocalizedData.DirectoryType = $Directory.Type
                            $LocalizedData.Group = ConvertTo-RfText $Group.Group
                            $LocalizedData.Role = ConvertTo-RfText $Group.Role -Label
                        }
                    }
                })
            $Snmp = $Alerting.Snmp
            $Community = $(if ($Snmp.CommunityDefault) { $LocalizedData.CommunityDefault } elseif ($Snmp.CommunitySet -eq $true) { $LocalizedData.CommunitySet } elseif ($Snmp.CommunitySet -eq $false) { $LocalizedData.CommunityEmpty })
            $SnmpObj = & $NewList @(
                , @($LocalizedData.Enabled, $Snmp.Enabled)
                , @($LocalizedData.Versions, $Snmp.Versions)
                , @($LocalizedData.Port, $Snmp.Port)
                , @($LocalizedData.Community, $Community)
                , @($LocalizedData.SnmpUsers, $Snmp.Users)
                , @($LocalizedData.TrapPort, $Snmp.TrapPort)
                , @($LocalizedData.TrapFormat, $Snmp.TrapFormat)
                , @($LocalizedData.Contact, $Snmp.Contact)
                , @($LocalizedData.Location, $Snmp.Location)
            )
            $SmtpObj = $(if ($Alerting.Smtp) {
                    if ($Alerting.Smtp.Server) {
                        & $NewList @(
                            , @($LocalizedData.Enabled, $Alerting.Smtp.Enabled)
                            , @($LocalizedData.SmtpServer, $Alerting.Smtp.Server)
                            , @($LocalizedData.Port, $Alerting.Smtp.Port)
                            , @($LocalizedData.Encryption, $Alerting.Smtp.Encryption, 'Label')
                            , @($LocalizedData.Authentication, $Alerting.Smtp.Authentication, 'Label')
                            , @($LocalizedData.Sender, $Alerting.Smtp.Sender)
                        )
                    }
                })
            $TargetObj = @(foreach ($Target in ($Alerting.Targets | Sort-Object -Property Type, Destination)) {
                    [PSCustomObject][ordered]@{
                        $LocalizedData.TargetType = $LocalizedData["Target$($Target.Type)"]
                        $LocalizedData.Destination = ConvertTo-RfText $Target.Destination
                        $LocalizedData.Enabled = ConvertTo-RfText $Target.Enabled
                    }
                })
            $Lockout = $(if ([int]$Security.LockoutThreshold -gt 0) { $LocalizedData.LockoutText -f $Security.LockoutThreshold, $Security.LockoutSeconds })
            $SecurityObj = & $NewList @(
                , @($LocalizedData.Tls, $Security.Tls)
                , @($LocalizedData.Lockout, $Lockout)
                , @($LocalizedData.PasswordLength, $Security.PasswordLength)
                , @($LocalizedData.SessionTimeout, $(if ($Security.SessionMinutes) { '{0} min' -f $Security.SessionMinutes }))
                , @($LocalizedData.SecurityState, $Security.SecurityState, 'Label')
                , @($LocalizedData.Fips, $Security.Fips, 'Label')
                , @($LocalizedData.Lockdown, $Security.Lockdown, 'Label')
                , @($LocalizedData.CertificateSubject, $Security.Certificate.Subject)
                , @($LocalizedData.CertificateIssuer, $Security.Certificate.Issuer)
                , @($LocalizedData.CertificateExpiration, $(if ($Security.Certificate.ValidUntil) { $Security.Certificate.ValidUntil.Substring(0, 10) }))
            )

            $SnmpFindings = @(
                if ($Healthcheck.ManagerConfig.SnmpCommunity -and $Snmp.Enabled -and $Snmp.CommunityDefault -and ($Snmp.Versions.Count -eq 0 -or @($Snmp.Versions | Where-Object { $_ -ne 'SNMPv3' }).Count -gt 0)) {
                    $SnmpObj | Set-Style -Style Warning -Property $LocalizedData.Community
                    New-RfFinding -Finding $LocalizedData.CommunityFinding -Recommendation $LocalizedData.CommunityBP
                }
            )
            $TargetFindings = @(
                if ($Healthcheck.ManagerConfig.AlertDestination -and @($Alerting.Targets | Where-Object { $_.Enabled -and $_.Type -ne 'Telemetry' }).Count -eq 0) {
                    New-RfFinding -Finding $LocalizedData.TargetFinding -Recommendation $LocalizedData.TargetBP
                }
            )
            $SecurityFindings = @(
                if ($Healthcheck.ManagerConfig.TlsVersion -and $Security.WeakTls) {
                    $SecurityObj | Set-Style -Style Warning -Property $LocalizedData.Tls
                    New-RfFinding -Finding ($LocalizedData.TlsFinding -f ($Security.Tls -join ', ')) -Recommendation $LocalizedData.TlsBP
                }
                if ($Healthcheck.ManagerConfig.CertificateExpiration -and $Security.Certificate.ValidUntil) {
                    $Expires = [DateTime]::ParseExact($Security.Certificate.ValidUntil, 'yyyy-MM-dd HH:mm', [System.Globalization.CultureInfo]::InvariantCulture)
                    $Days = [math]::Floor(($Expires - [DateTime]::UtcNow).TotalDays)
                    if ($Days -lt 60) {
                        $SecurityObj | Set-Style -Style Warning -Property $LocalizedData.CertificateExpiration
                        $Text = $(if ($Days -lt 0) { $LocalizedData.CertificateExpired } else { $LocalizedData.CertificateExpiring })
                        New-RfFinding -Finding ($Text -f $Security.Certificate.ValidUntil.Substring(0, 10)) -Recommendation $LocalizedData.CertificateBP
                    }
                }
            )

            Section -Style Heading2 $LocalizedData.Heading {
                Paragraph ($LocalizedData.Paragraph -f $RfObjectName)
                if ($NetworkObj) {
                    Section -Style Heading3 $LocalizedData.HeadingNetwork {
                        Write-RfTable -InputObject $NetworkObj -Title $LocalizedData.HeadingNetwork -List -ColumnWidths 40, 60
                    }
                }
                if ($AccountObj.Count -gt 0) {
                    Section -Style Heading3 $LocalizedData.HeadingAccounts {
                        Write-RfTable -InputObject $AccountObj -Title $LocalizedData.HeadingAccounts -ColumnWidths 8, 30, 20, 13, 12, 17
                    }
                }
                if ($DirectoryObj.Count -gt 0) {
                    Section -Style Heading3 $LocalizedData.HeadingDirectory {
                        Write-RfTable -InputObject $DirectoryObj -Title $LocalizedData.HeadingDirectory -ColumnWidths 22, 13, 30, 35
                        if ($GroupObj.Count -gt 0) {
                            BlankLine
                            Write-RfTable -InputObject $GroupObj -Title $LocalizedData.HeadingGroups -ColumnWidths 22, 48, 30
                        }
                    }
                }
                if ($SnmpObj) {
                    Section -Style Heading3 $LocalizedData.HeadingSnmp {
                        Write-RfTable -InputObject $SnmpObj -Title $LocalizedData.HeadingSnmp -List -ColumnWidths 40, 60
                        Write-RfHealthCheck -Area $LocalizedData.HeadingSnmp -Finding $SnmpFindings
                    }
                }
                if ($Alerting.Smtp) {
                    Section -Style Heading3 $LocalizedData.HeadingSmtp {
                        if ($SmtpObj) {
                            Write-RfTable -InputObject $SmtpObj -Title $LocalizedData.HeadingSmtp -List -ColumnWidths 40, 60
                        } else {
                            Paragraph $LocalizedData.NoSmtp
                        }
                    }
                }
                Section -Style Heading3 $LocalizedData.HeadingTargets {
                    if ($Alerting.AlertsEnabled -eq $false) {
                        Paragraph $LocalizedData.AlertsDisabled
                        BlankLine
                    }
                    if ($TargetObj.Count -gt 0) {
                        Write-RfTable -InputObject $TargetObj -Title $LocalizedData.HeadingTargets -ColumnWidths 25, 60, 15
                    } else {
                        Paragraph $LocalizedData.NoTargets
                    }
                    Write-RfHealthCheck -Area $LocalizedData.HeadingTargets -Finding $TargetFindings
                }
                if ($SecurityObj) {
                    Section -Style Heading3 $LocalizedData.HeadingSecurity {
                        Write-RfTable -InputObject $SecurityObj -Title $LocalizedData.HeadingSecurity -List -ColumnWidths 40, 60
                        Write-RfHealthCheck -Area $LocalizedData.HeadingSecurity -Finding $SecurityFindings
                    }
                }
            }
        } catch {
            Write-PScriboMessage -IsWarning ($LocalizedData.ErrorMessage -f $RfObjectName, $_.Exception.Message)
        }
    }

    end {}
}
