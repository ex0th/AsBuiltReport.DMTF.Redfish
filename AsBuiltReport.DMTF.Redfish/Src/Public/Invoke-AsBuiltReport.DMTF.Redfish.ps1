function Invoke-AsBuiltReport.DMTF.Redfish {
    <#
    .SYNOPSIS
        PowerShell script to document server hardware through the Redfish API in Word/HTML/Text formats
    .DESCRIPTION
        Documents servers in Word/HTML/Text formats using PScribo. The data is read from the Redfish API of the
        management controller (HPE iLO, Dell iDRAC, Lenovo XClarity Controller and others). No vendor module is
        needed and nothing is changed on the server.
    .PARAMETER Target
        One or more management controllers (host name, IP address or https URL). A folder with a Redfish mockup is
        accepted as well, e.g. a capture of a server that cannot be reached.
    .PARAMETER Credential
        An account of the management controller with read access. It is used for all targets of the run.
    .NOTES
        Author:         Silas Süßmilch
        Github:         ex0th
        Credits:        Iain Brighton (@iainbrighton) - PScribo module
                        Martin Cooper (@mc1903) - AsBuiltReport.HPE.iLO, the model for the chapters
    .LINK
        https://github.com/ex0th/AsBuiltReport.DMTF.Redfish
    .EXAMPLE
        PS C:\> New-AsBuiltReport -Report DMTF.Redfish -Target 'ilo01.example.com' -Credential $Credential -Format Html,Word -EnableHealthCheck -OutputFolderPath 'C:\Reports'
    #>
    # New-AsBuiltReport calls this function with -Target and -Credential. -Token and -UseInteractiveAuth are not
    # supported, because a management controller needs a user name and password.
    [CmdletBinding()]
    param (
        [String[]] $Target,
        [PSCredential] $Credential
    )

    # State in module scope, read by the section functions:
    #   Report, InfoLevel, Options     report configuration
    #   RfConnection, RfVendor         current Redfish service
    #   RfSystem, RfManager, RfChassis current server, its controller and chassis
    #   RfObjectName                   server name used in table names
    #   RfFindings                     findings for the Health Check Summary

    Write-ReportModuleInfo -ModuleName 'DMTF.Redfish'

    $script:Report = $ReportConfig.Report
    $script:InfoLevel = $ReportConfig.InfoLevel
    $script:Options = $ReportConfig.Options
    $LocalizedData = $reportTranslate.InvokeAsBuiltReportDMTFRedfish

    foreach ($Item in $Target) {
        $script:RfConnection = $null
        try {
            Write-PScriboMessage ($LocalizedData.Connecting -f $Item)
            $ConnectParams = @{
                Target = $Item
                SkipCertificateCheck = [bool]$Options.SkipCertificateCheck
                TimeoutSec = $(if ([int]$Options.TimeoutSec -gt 0) { [int]$Options.TimeoutSec } else { 60 })
                UseExpand = ($Options.UseExpand -ne $false)
            }
            if ($Credential) {
                $ConnectParams['Credential'] = $Credential
            }
            $script:RfConnection = Connect-RfService @ConnectParams

            $Systems = @(Get-RfCollection -Connection $RfConnection -Uri (Get-RfValue $RfConnection.Root 'Systems'))
            if ($Systems.Count -eq 0) {
                throw ($LocalizedData.NoSystem -f $Item, ($RfConnection.Errors -join ' '))
            }
            $AllChassis = $null
            $Managers = $null

            foreach ($SystemItem in $Systems) {
                $script:RfSystem = $SystemItem
                $script:RfFindings = New-Object -TypeName System.Collections.Generic.List[Object]
                $script:RfVendor = $(if ($RfConnection.Vendor -ne 'Other') { $RfConnection.Vendor } else { Resolve-RfVendor -Manufacturer (Get-RfValue $SystemItem 'Manufacturer') })

                # Prefer the linked controller and chassis; enclosures and backplanes have neither fans nor power supplies.
                $script:RfManager = Get-RfResource -Connection $RfConnection -Uri (Get-RfValue $SystemItem 'Links.ManagedBy.0')
                if (-not $RfManager) {
                    if ($null -eq $Managers) {
                        $Managers = @(Get-RfCollection -Connection $RfConnection -Uri (Get-RfValue $RfConnection.Root 'Managers'))
                    }
                    $script:RfManager = $Managers | Select-Object -First 1
                }
                $Linked = @(Get-RfCollection -Connection $RfConnection -Uri @(Get-RfValue $SystemItem 'Links.Chassis' | Where-Object { $_ }))
                $Suitable = { (Get-RfValue $_ 'Power', 'PowerSubsystem', 'Thermal', 'ThermalSubsystem', 'NetworkAdapters') }
                $script:RfChassis = $Linked | Where-Object $Suitable | Select-Object -First 1
                if (-not $RfChassis) {
                    if ($null -eq $AllChassis) {
                        $AllChassis = @(Get-RfCollection -Connection $RfConnection -Uri (Get-RfValue $RfConnection.Root 'Chassis'))
                    }
                    $script:RfChassis = $AllChassis | Where-Object $Suitable | Select-Object -First 1
                }

                $script:RfObjectName = Get-RfValue $SystemItem 'HostName'
                if (-not $RfObjectName) {
                    $script:RfObjectName = $RfConnection.Name
                }
                if ($Systems.Count -gt 1) {
                    $script:RfObjectName = '{0} ({1})' -f $RfObjectName, (Get-RfValue $SystemItem 'Id', 'Name')
                }
                Write-PScriboMessage ($LocalizedData.SystemFound -f $RfObjectName, (Get-RfValue $SystemItem 'Manufacturer'), (Get-RfValue $SystemItem 'Model'), $RfVendor)

                Section -Style Heading1 $RfObjectName {
                    Paragraph ($LocalizedData.ParagraphTarget -f $RfObjectName, $RfConnection.Name)
                    BlankLine
                    if ($RfVendor -notin 'HPE', 'Dell', 'Lenovo') {
                        Paragraph ($LocalizedData.UntestedVendor -f (ConvertTo-RfText (Get-RfValue $SystemItem 'Manufacturer')))
                        BlankLine
                    }
                    Get-AbrRfSystem
                    Get-AbrRfManager
                    Get-AbrRfManagerConfig
                    Get-AbrRfProcessor
                    Get-AbrRfMemory
                    Get-AbrRfStorage
                    Get-AbrRfNetwork
                    Get-AbrRfPCIe
                    Get-AbrRfPower
                    Get-AbrRfCooling
                    Get-AbrRfFirmware
                    Get-AbrRfLog
                    Get-AbrRfHealthCheckSummary
                }
            }
            foreach ($ReadError in $RfConnection.Errors) {
                Write-PScriboMessage -IsWarning ($LocalizedData.ReadError -f $RfConnection.Name, $ReadError)
            }
            Write-PScriboMessage ($LocalizedData.Requests -f $RfConnection.Name, $RfConnection.RequestCount)
        } catch {
            # Name the reason in the report, so that a failed target does not lead to an empty document.
            $FailedMessage = ($LocalizedData.TargetFailed -f $Item, $_.Exception.Message)
            Write-PScriboMessage -IsWarning $FailedMessage
            Section -Style Heading1 $Item {
                Paragraph $FailedMessage
            }
        } finally {
            Disconnect-RfService -Connection $script:RfConnection
            foreach ($Name in 'RfConnection', 'RfVendor', 'RfSystem', 'RfManager', 'RfChassis', 'RfObjectName', 'RfFindings') {
                Set-Variable -Name $Name -Scope Script -Value $null
            }
        }
    }
}
