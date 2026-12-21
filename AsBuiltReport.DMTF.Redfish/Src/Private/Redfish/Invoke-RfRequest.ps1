function Invoke-RfRequest {
    <#
    .SYNOPSIS
        Sends one request to a Redfish service and returns status code, headers and body.
    .DESCRIPTION
        GET reads data. POST and DELETE are used for the login session only. Busy controllers (429, 502, 503, 504)
        are asked again after a short pause. HTTP errors are returned as status code, connection errors are thrown.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)]
        [Object] $Connection,

        [Parameter(Mandatory)]
        [String] $Uri,

        [ValidateSet('GET', 'POST', 'DELETE')]
        [String] $Method = 'GET',

        [String] $Body
    )

    $Base = [System.Uri]$Connection.Location
    $RequestUri = New-Object -TypeName System.Uri -ArgumentList $Base, $Uri
    $Attempt = 0
    $Redirects = 0
    while ($true) {
        # Links and redirects must stay on the target, otherwise the token would be sent elsewhere.
        if ($RequestUri.GetLeftPart([System.UriPartial]::Authority) -ne $Base.GetLeftPart([System.UriPartial]::Authority)) {
            throw "The service refers to another host ($($RequestUri.Host)). The request was not sent."
        }
        $Request = New-Object -TypeName System.Net.Http.HttpRequestMessage -ArgumentList (New-Object -TypeName System.Net.Http.HttpMethod -ArgumentList $Method), $RequestUri
        try {
            [void]$Request.Headers.TryAddWithoutValidation('Accept', 'application/json')
            [void]$Request.Headers.TryAddWithoutValidation('OData-Version', '4.0')
            if ($Connection.Token) {
                [void]$Request.Headers.TryAddWithoutValidation('X-Auth-Token', $Connection.Token)
            } elseif ($Connection.BasicAuth) {
                [void]$Request.Headers.TryAddWithoutValidation('Authorization', $Connection.BasicAuth)
            }
            if ($Body) {
                $Request.Content = New-Object -TypeName System.Net.Http.StringContent -ArgumentList $Body, ([System.Text.Encoding]::UTF8), 'application/json'
            }
            $Connection.RequestCount++
            try {
                $Response = $Connection.Client.SendAsync($Request).GetAwaiter().GetResult()
            } catch {
                # The innermost exception names the real reason, e.g. a certificate or name resolution error.
                $Reason = $_.Exception
                while ($Reason.InnerException) {
                    $Reason = $Reason.InnerException
                }
                throw "No connection to $($RequestUri.Host): $($Reason.Message)"
            }
            try {
                $Status = [int]$Response.StatusCode
                $Location = $null
                if ($Response.Headers.Location) {
                    $Location = [string]$Response.Headers.Location
                }
                $Token = $null
                if ($Response.Headers.Contains('X-Auth-Token')) {
                    $Token = [string]@($Response.Headers.GetValues('X-Auth-Token'))[0]
                }
                $Content = $Response.Content.ReadAsStringAsync().GetAwaiter().GetResult()
            } finally {
                $Response.Dispose()
            }
        } finally {
            $Request.Dispose()
        }

        if ($Method -eq 'GET' -and $Status -in 301, 302, 307, 308 -and $Location -and $Redirects -lt 3) {
            $Redirects++
            $RequestUri = New-Object -TypeName System.Uri -ArgumentList $RequestUri, $Location
            continue
        }
        if ($Method -eq 'GET' -and $Status -in 429, 502, 503, 504 -and $Attempt -lt 2) {
            $Attempt++
            Start-Sleep -Seconds (2 * $Attempt)
            continue
        }
        return [PSCustomObject]@{ StatusCode = $Status; Content = $Content; Location = $Location; Token = $Token }
    }
}
