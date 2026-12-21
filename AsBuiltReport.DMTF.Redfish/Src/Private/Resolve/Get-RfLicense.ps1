function Get-RfLicense {
    <#
    .SYNOPSIS
        Returns the licenses of the management controller. License keys and entitlement IDs are never returned.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [Object] $Connection,
        [AllowNull()] [Object] $Manager,
        [String] $Vendor = 'Other'
    )

    if ($Vendor -eq 'HPE') {
        $HpeLicenses = @(Get-RfCollection -Connection $Connection -Uri (Get-RfValue $Manager 'Oem.Hpe.Links.LicenseService'))
        if ($HpeLicenses.Count -gt 0) {
            foreach ($License in $HpeLicenses) {
                [PSCustomObject]@{
                    Name = Get-RfValue $License 'License', 'Name'
                    Type = Get-RfValue $License 'LicenseType'
                    Expiration = ConvertTo-RfDateTime (Get-RfValue $License 'LicenseExpire')
                    Health = $null
                }
            }
            return
        }
    }
    # Dell uses the entitlement ID as name, the readable description is part of the OEM license.
    $Description = @{}
    if ($Vendor -eq 'Dell') {
        $ManagerUri = Get-RfValue $Manager '@odata.id'
        if ($ManagerUri) {
            foreach ($License in @(Get-RfCollection -Connection $Connection -Uri "$ManagerUri/Oem/Dell/DellLicenses")) {
                $Description[[string](Get-RfValue $License 'Id')] = (@(Get-RfValue $License 'LicenseDescription') -join ', ')
            }
        }
    }
    $Service = Get-RfResource -Connection $Connection -Uri (Get-RfValue $Connection.Root 'LicenseService')
    foreach ($License in @(Get-RfCollection -Connection $Connection -Uri (Get-RfValue $Service 'Licenses'))) {
        $Id = [string](Get-RfValue $License 'Id')
        $Name = $Description[$Id]
        if (-not $Name) {
            $Name = $(if ($Vendor -eq 'Dell') { $null } else { Get-RfValue $License 'Name', 'Description' })
        }
        [PSCustomObject]@{
            Name = $Name
            Type = Get-RfValue $License 'LicenseType'
            Expiration = ConvertTo-RfDateTime (Get-RfValue $License 'ExpirationDate')
            Health = Get-RfValue $License 'Status.Health'
        }
    }
}
