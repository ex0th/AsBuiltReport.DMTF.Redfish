function Get-RfManagerSecurity {
    <#
    .SYNOPSIS
        Returns access settings of the management controller: TLS versions, lockout, password rules, HTTPS certificate.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [Object] $Connection,
        [AllowNull()] [Object] $Manager,
        [String] $Vendor = 'Other'
    )

    $Protocol = Get-RfResource -Connection $Connection -Uri (Get-RfValue $Manager 'NetworkProtocol')
    $Accounts = Get-RfResource -Connection $Connection -Uri (Get-RfValue $Connection.Root 'AccountService')
    $Result = [PSCustomObject]@{
        Tls = @()
        WeakTls = $false
        LockoutThreshold = Get-RfValue $Accounts 'AccountLockoutThreshold'
        LockoutSeconds = Get-RfValue $Accounts 'AccountLockoutDuration'
        PasswordLength = Get-RfValue $Accounts 'MinPasswordLength'
        SessionMinutes = $null
        Fips = $null
        SecurityState = $null
        Lockdown = $null
        Certificate = $null
    }
    $GetName = {
        param ($Name)
        # Redfish returns an object, iLO a text such as 'CN = ilo01, O = Example'.
        if ($Name -is [string]) {
            if ($Name -match 'CN\s*=\s*([^,]+)') { $Matches[1].Trim() } else { $Name }
        } else {
            Get-RfValue $Name 'CommonName', 'DisplayString', 'Organization'
        }
    }
    $Certificate = @(Get-RfCollection -Connection $Connection -Uri (Get-RfValue $Protocol 'HTTPS.Certificates'))[0]

    if ($Vendor -eq 'Dell') {
        $Attribute = Get-RfDellAttribute -Connection $Connection -Manager $Manager
        $Result.Tls = @($Attribute['WebServer.1.TLSProtocol'] | Where-Object { $_ })
        $Result.WeakTls = ($Result.Tls -join ' ') -match '1\.[01]'
        if ($Attribute['WebServer.1.Timeout']) {
            $Result.SessionMinutes = [math]::Round([int]$Attribute['WebServer.1.Timeout'] / 60)
        }
        if (-not $Result.LockoutThreshold -and $Attribute['IPBlocking.1.BlockEnable'] -eq 'Enabled') {
            $Result.LockoutThreshold = $Attribute['IPBlocking.1.FailCount']
            $Result.LockoutSeconds = $Attribute['IPBlocking.1.PenaltyTime']
        }
        if ($null -eq $Result.PasswordLength) {
            $Result.PasswordLength = $Attribute['Security.1.PasswordMinimumLength']
        }
        $Result.Fips = $Attribute['Security.1.FIPSMode']
        $Result.Lockdown = $Attribute['Lockdown.1.SystemLockdown']
    } elseif ($Vendor -eq 'HPE') {
        $Security = Get-RfResource -Connection $Connection -Uri (Get-RfValue $Manager 'Oem.Hpe.Links.SecurityService')
        $Versions = Get-RfValue $Security 'TLSVersion'
        if ($Versions) {
            $Result.Tls = @($Versions.PSObject.Properties | Where-Object { $_.Value -eq 'Enabled' } | ForEach-Object { $_.Name -replace '^TLS(\d)_(\d)$', 'TLS $1.$2' })
            $Result.WeakTls = @($Result.Tls | Where-Object { $_ -in 'TLS 1.0', 'TLS 1.1' }).Count -gt 0
        }
        $Result.SecurityState = Get-RfValue $Security 'SecurityState'
        $Result.SessionMinutes = Get-RfValue $Manager 'Oem.Hpe.IdleConnectionTimeoutMinutes'
        if (-not $Certificate) {
            $Certificate = Get-RfValue (Get-RfResource -Connection $Connection -Uri (Get-RfValue $Security 'Links.HttpsCert')) 'X509CertificateInformation'
        }
    } elseif ($Vendor -eq 'Lenovo') {
        $Result.SessionMinutes = Get-RfValue $Accounts 'Oem.Lenovo.WebInactivitySessionTimeout'
    }

    if ($Certificate) {
        $Result.Certificate = [PSCustomObject]@{
            Subject = & $GetName (Get-RfValue $Certificate 'Subject')
            Issuer = & $GetName (Get-RfValue $Certificate 'Issuer')
            ValidUntil = ConvertTo-RfDateTime (Get-RfValue $Certificate 'ValidNotAfter')
        }
    }
    $Result
}
