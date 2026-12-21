function Get-RfFirmware {
    <#
    .SYNOPSIS
        Returns the installed firmware versions.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [Object] $Connection,
        [String] $Vendor = 'Other'
    )

    $Service = Get-RfResource -Connection $Connection -Uri (Get-RfValue $Connection.Root 'UpdateService')
    $Items = @(Get-RfCollection -Connection $Connection -Uri (Get-RfValue $Service 'FirmwareInventory'))
    if ($Vendor -eq 'Dell') {
        # iDRAC lists installed, current, previous and available versions side by side.
        $Installed = @($Items | Where-Object { (Get-RfValue $_ 'Id') -like 'Installed-*' })
        if ($Installed.Count -gt 0) {
            $Items = $Installed
        } else {
            $Items = @($Items | Where-Object { (Get-RfValue $_ 'Id') -notmatch '^(Previous|Available)-' })
        }
    }
    $Rows = foreach ($Item in $Items) {
        $Version = Get-RfValue $Item 'Version'
        # Empty banks have no version ("-*" on Lenovo XCC, "Not Present" on Supermicro).
        if (-not $Version -or $Version -in '-*', '-', 'Not Present', 'N/A') {
            continue
        }
        $Name = Get-RfValue $Item 'Name', 'Id'
        if ($Vendor -eq 'Lenovo') {
            # XCC uses the same name for primary and backup bank, the ID is unique.
            $Name = Get-RfValue $Item 'Id', 'Name'
        }
        [PSCustomObject]@{
            Name = $Name
            Version = $Version
            Location = Get-RfValue $Item 'Oem.Hpe.DeviceContext'
            ReleaseDate = ConvertTo-RfDateTime (Get-RfValue $Item 'ReleaseDate') -DateOnly
        }
    }
    $Rows | Sort-Object -Property Name, Location, Version -Unique
}
