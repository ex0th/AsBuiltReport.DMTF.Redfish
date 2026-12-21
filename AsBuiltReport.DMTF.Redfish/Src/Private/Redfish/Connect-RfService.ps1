function Connect-RfService {
    <#
    .SYNOPSIS
        Opens a Redfish service or a mockup folder and detects the vendor.
    .DESCRIPTION
        Logs in with a Redfish session and falls back to basic authentication if the service offers no sessions.
        The session is closed by Disconnect-RfService.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)]
        [String] $Target,

        [PSCredential] $Credential,

        [Switch] $SkipCertificateCheck,

        [Int] $TimeoutSec = 60,

        [Boolean] $UseExpand = $true
    )

    $Address = ConvertFrom-RfTarget -Target $Target
    $Connection = [PSCustomObject]@{
        Name = $Address.Name
        Mode = $Address.Mode
        Location = $Address.Location
        Client = $null
        Token = $null
        BasicAuth = $null
        SessionUri = $null
        ExpandQuery = $null
        Cache = @{}
        Errors = New-Object -TypeName System.Collections.Generic.List[String]
        RequestCount = 0
        Root = $null
        Vendor = $null
    }

    try {
        if ($Connection.Mode -eq 'Http') {
            $Connection.Client = New-RfHttpClient -SkipCertificateCheck:$SkipCertificateCheck -TimeoutSec $TimeoutSec
        }
        # The service root is readable without a login.
        $Connection.Root = Get-RfResource -Connection $Connection -Uri '/redfish/v1/'
        if (-not $Connection.Root) {
            throw "No Redfish service found at $($Connection.Location). $($Connection.Errors -join ' ')"
        }

        if ($Connection.Mode -eq 'Http') {
            if (-not $Credential) {
                throw 'A credential is required to read a Redfish service.'
            }
            $Login = $Credential.GetNetworkCredential()
            # Down-level names (DOMAIN\user) stay complete.
            $UserName = $Credential.UserName.TrimStart('\')
            $SessionsUri = Get-RfValue $Connection.Root 'Links.Sessions.@odata.id'
            if (-not $SessionsUri) {
                $SessionsUri = '/redfish/v1/SessionService/Sessions'
            }
            $Response = Invoke-RfRequest -Connection $Connection -Uri $SessionsUri -Method POST -Body (@{ UserName = $UserName; Password = $Login.Password } | ConvertTo-Json -Compress)
            if ($Response.StatusCode -in 200, 201 -and $Response.Token) {
                $Connection.Token = $Response.Token
                $Connection.SessionUri = $Response.Location
                if (-not $Connection.SessionUri -and $Response.Content) {
                    $Connection.SessionUri = Get-RfValue ($Response.Content | ConvertFrom-Json) '@odata.id'
                }
            } elseif ($Response.StatusCode -in 400, 401, 403) {
                # No second attempt with basic authentication: it would count as another failed login.
                throw "Login failed (HTTP $($Response.StatusCode)). Check user name, password and the Redfish or login privilege of the account."
            } else {
                $Connection.BasicAuth = 'Basic ' + [Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes("${UserName}:$($Login.Password)"))
                $Check = Invoke-RfRequest -Connection $Connection -Uri '/redfish/v1/Systems'
                if ($Check.StatusCode -ne 200) {
                    throw "Login failed (HTTP $($Check.StatusCode))."
                }
            }
            # Some services show more properties in the service root after the login.
            $Connection.Cache.Clear()
            $Root = Get-RfResource -Connection $Connection -Uri '/redfish/v1/'
            if ($Root) {
                $Connection.Root = $Root
            }
            $Expand = Get-RfValue $Connection.Root 'ProtocolFeaturesSupported.ExpandQuery'
            if ($UseExpand -and $Expand -and $Expand.NoLinks -eq $true) {
                $Connection.ExpandQuery = $(if ($Expand.Levels -eq $true) { '$expand=.($levels=1)' } else { '$expand=.' })
            }
        }
        $Connection.Vendor = Resolve-RfVendor -Root $Connection.Root
        $Connection
    } catch {
        Disconnect-RfService -Connection $Connection
        throw
    }
}
