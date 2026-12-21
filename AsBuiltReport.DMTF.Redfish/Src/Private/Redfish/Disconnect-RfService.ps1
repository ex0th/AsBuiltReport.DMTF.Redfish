function Disconnect-RfService {
    <#
    .SYNOPSIS
        Closes the Redfish session, so that it does not occupy one of the few sessions of the controller.
    #>
    [CmdletBinding()]
    param (
        [Object] $Connection
    )

    if (-not $Connection) {
        return
    }
    if ($Connection.Token -and $Connection.SessionUri) {
        try {
            [void](Invoke-RfRequest -Connection $Connection -Uri $Connection.SessionUri -Method DELETE)
        } catch {
            Write-Verbose "The session on $($Connection.Name) could not be closed: $($_.Exception.Message)"
        }
    }
    $Connection.Token = $null
    $Connection.BasicAuth = $null
    if ($Connection.Client) {
        $Connection.Client.Dispose()
        $Connection.Client = $null
    }
}
