function Get-AbrRfSystem {
    <#
    .SYNOPSIS
        Used by As Built Report to document model, serial number, BIOS and health of a server.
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
        $LocalizedData = $reportTranslate.GetAbrRfSystem
        Write-PScriboMessage ($LocalizedData.InfoLevel -f $InfoLevel.System)
    }

    process {
        try {
            if ([int]$InfoLevel.System -lt 1) {
                return
            }
            Write-PScriboMessage ($LocalizedData.Collecting -f $RfObjectName)

            $Secure = Get-RfResource -Connection $RfConnection -Uri (Get-RfValue $RfSystem 'SecureBoot')
            $SecureBoot = Get-RfValue $Secure 'SecureBootCurrentBoot'
            if (-not $SecureBoot -and $null -ne (Get-RfValue $Secure 'SecureBootEnable')) {
                $SecureBoot = $(if ($Secure.SecureBootEnable) { 'Enabled' } else { 'Disabled' })
            }
            $Tpm = @(Get-RfValue $RfSystem 'TrustedModules' | Where-Object { $_ -and (Get-RfValue $_ 'Status.State') -eq 'Enabled' }) | Select-Object -First 1
            $TpmText = $(if ($Tpm) { (@((Get-RfValue $Tpm 'InterfaceType'), (Get-RfValue $Tpm 'FirmwareVersion')) | Where-Object { $_ }) -join ', ' })
            $MemoryGiB = Get-RfValue $RfSystem 'MemorySummary.TotalSystemMemoryGiB'
            $ProcessorCount = Get-RfValue $RfSystem 'ProcessorSummary.Count'
            $Health = Get-RfValue $RfSystem 'Status.HealthRollup', 'Status.Health'

            $Obj = [PSCustomObject][ordered]@{
                $LocalizedData.HostName = ConvertTo-RfText (Get-RfValue $RfSystem 'HostName')
                $LocalizedData.Manufacturer = ConvertTo-RfText (Get-RfValue $RfSystem 'Manufacturer')
                # Lenovo and others may only name the product in the chassis.
                $LocalizedData.Model = ConvertTo-RfText (Get-RfValue $RfSystem 'Model')
                $LocalizedData.SerialNumber = ConvertTo-RfText (Get-RfValue $RfSystem 'SerialNumber')
                $LocalizedData.Sku = ConvertTo-RfText (Get-RfValue $RfSystem 'SKU')
                $LocalizedData.AssetTag = ConvertTo-RfText (Get-RfValue $RfSystem 'AssetTag')
                $LocalizedData.Uuid = ConvertTo-RfText (Get-RfValue $RfSystem 'UUID')
                $LocalizedData.Processors = $(if ($ProcessorCount) { '{0} x {1}' -f $ProcessorCount, ((ConvertTo-RfText (Get-RfValue $RfSystem 'ProcessorSummary.Model')) -replace '\s+', ' ') } else { '--' })
                $LocalizedData.Memory = $(if ($MemoryGiB) { '{0} GiB' -f (ConvertTo-RfText ([double]$MemoryGiB)) } else { '--' })
                $LocalizedData.Bios = ConvertTo-RfText (Get-RfValue $RfSystem 'BiosVersion')
                $LocalizedData.BootMode = ConvertTo-RfText (Get-RfValue $RfSystem 'Boot.BootSourceOverrideMode')
                $LocalizedData.SecureBoot = ConvertTo-RfText $SecureBoot -Label
                $LocalizedData.Tpm = ConvertTo-RfText $TpmText
                $LocalizedData.PowerState = ConvertTo-RfText (Get-RfValue $RfSystem 'PowerState') -Label
                $LocalizedData.Health = ConvertTo-RfText $Health -Label
            }
            $Findings = @(
                if ($Healthcheck.System.Health -and $Health -in 'Critical', 'Warning') {
                    $Obj | Set-Style -Style $Health -Property $LocalizedData.Health
                    New-RfFinding -Severity $Health -Finding ($LocalizedData.HealthFinding -f $RfObjectName, (ConvertTo-RfText $Health -Label)) -Recommendation $LocalizedData.HealthBP
                }
                if ($Healthcheck.System.SecureBoot -and $SecureBoot -eq 'Disabled') {
                    $Obj | Set-Style -Style Warning -Property $LocalizedData.SecureBoot
                    New-RfFinding -Finding $LocalizedData.SecureBootFinding -Recommendation $LocalizedData.SecureBootBP
                }
            )
            Section -Style Heading2 $LocalizedData.Heading {
                Paragraph ($LocalizedData.Paragraph -f $RfObjectName)
                BlankLine
                Write-RfTable -InputObject $Obj -Title $LocalizedData.Heading -List -ColumnWidths 40, 60
                Write-RfHealthCheck -Area $LocalizedData.Heading -Finding $Findings
            }
        } catch {
            Write-PScriboMessage -IsWarning ($LocalizedData.ErrorMessage -f $RfObjectName, $_.Exception.Message)
        }
    }

    end {}
}
