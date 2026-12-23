function Get-RfAccount {
    <#
    .SYNOPSIS
        Returns the local user accounts of the management controller. Empty account slots are left out.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [Object] $Connection
    )

    $Service = Get-RfResource -Connection $Connection -Uri (Get-RfValue $Connection.Root 'AccountService')
    foreach ($Account in @(Get-RfCollection -Connection $Connection -Uri (Get-RfValue $Service 'Accounts'))) {
        $Name = Get-RfValue $Account 'UserName'
        if (-not $Name) {
            continue
        }
        [PSCustomObject]@{
            Id = Get-RfValue $Account 'Id'
            Name = $Name
            Role = Get-RfValue $Account 'RoleId'
            Enabled = Get-RfValue $Account 'Enabled'
            Locked = Get-RfValue $Account 'Locked'
            PasswordExpiration = ConvertTo-RfDateTime (Get-RfValue $Account 'PasswordExpiration') -DateOnly
        }
    }
}
