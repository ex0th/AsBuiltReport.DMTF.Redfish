function Get-RfDirectory {
    <#
    .SYNOPSIS
        Returns the directory services (Active Directory, LDAP) and their group assignments.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [Object] $Connection
    )

    $Service = Get-RfResource -Connection $Connection -Uri (Get-RfValue $Connection.Root 'AccountService')
    foreach ($Type in 'ActiveDirectory', 'LDAP') {
        $Provider = Get-RfValue $Service $Type
        if (-not $Provider) {
            continue
        }
        $Enabled = [bool](Get-RfValue $Provider 'ServiceEnabled')
        [PSCustomObject]@{
            Type = $(if ($Type -eq 'LDAP') { 'LDAP' } else { 'Active Directory' })
            Enabled = $Enabled
            # Unused entries consist of the port only, e.g. ':389'.
            Servers = @(Get-RfValue $Provider 'ServiceAddresses' | Where-Object { $_ -and $_ -notmatch '^:\d+$' -and $_ -ne '0.0.0.0' })
            BaseDn = @(Get-RfValue $Provider 'LDAPService.SearchSettings.BaseDistinguishedNames' | Where-Object { $_ })
            Groups = @(if ($Enabled) {
                    foreach ($Mapping in @(Get-RfValue $Provider 'RemoteRoleMapping')) {
                        $Group = Get-RfValue $Mapping 'RemoteGroup', 'RemoteUser'
                        if (-not $Group) {
                            continue
                        }
                        $Role = Get-RfValue $Mapping 'LocalRole'
                        if ($Role -like 'dirgroup*') {
                            # iLO creates one role per group; its privileges say more than its name.
                            $RoleUri = '{0}/{1}' -f "$(Get-RfValue $Service 'Roles.@odata.id')".TrimEnd('/'), $Role
                            $Privileges = @(Get-RfValue (Get-RfResource -Connection $Connection -Uri $RoleUri) 'AssignedPrivileges')
                            if ($Privileges.Count -gt 0) {
                                $Role = $Privileges -join ', '
                            }
                        }
                        [PSCustomObject]@{ Group = $Group; Role = $Role }
                    }
                })
        }
    }
}
