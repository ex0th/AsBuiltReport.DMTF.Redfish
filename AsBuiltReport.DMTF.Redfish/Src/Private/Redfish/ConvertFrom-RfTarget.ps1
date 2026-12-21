function ConvertFrom-RfTarget {
    <#
    .SYNOPSIS
        Splits a report target into the address of a Redfish service or the path of a Redfish mockup folder.
    .DESCRIPTION
        Accepts a host name or IP address with an optional port, a URL, or a folder that holds a Redfish mockup
        (redfish\v1\index.json). Unencrypted http is only accepted for the local computer, because the credential
        would otherwise cross the network in clear text.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)]
        [String] $Target
    )

    $Value = $Target.Trim()
    if ((Test-Path -LiteralPath $Value -PathType Container -ErrorAction SilentlyContinue)) {
        foreach ($Candidate in @($Value, (Join-Path $Value 'original'))) {
            $Index = [System.IO.Path]::Combine($Candidate, 'redfish', 'v1', 'index.json')
            if (Test-Path -LiteralPath $Index) {
                return [PSCustomObject]@{ Mode = 'Folder'; Location = (Resolve-Path -LiteralPath $Candidate).ProviderPath; Name = (Split-Path -Path $Value -Leaf) }
            }
        }
        throw "The folder '$Value' does not contain a Redfish mockup (redfish\v1\index.json)."
    }

    # A bare IPv6 address needs brackets in a URL.
    $Address = $null
    if ($Value -notmatch '^\[' -and [System.Net.IPAddress]::TryParse($Value, [ref]$Address) -and $Address.AddressFamily -eq 'InterNetworkV6') {
        $Value = "[$Value]"
    }
    if ($Value -notmatch '^[a-zA-Z][a-zA-Z0-9+.-]*://') {
        $Value = "https://$Value"
    }
    $Uri = $null
    if (-not [System.Uri]::TryCreate($Value, [System.UriKind]::Absolute, [ref]$Uri) -or $Uri.Scheme -notin 'https', 'http' -or -not $Uri.Host) {
        throw "'$Target' is not a valid host name, IP address or URL."
    }
    if ($Uri.UserInfo) {
        throw 'Do not put credentials into the target. Use the Credential parameter.'
    }
    if ($Uri.Scheme -eq 'http' -and -not $Uri.IsLoopback) {
        throw "'$Target' uses http. The credential would be sent unencrypted, use https."
    }
    $HostName = $Uri.Host.Trim('[', ']')
    $Location = $Uri.GetLeftPart([System.UriPartial]::Authority)
    if ($Uri.HostNameType -eq 'IPv6') {
        # .NET Framework writes IPv6 addresses in full length, PowerShell 7 in short form.
        $HostName = ([System.Net.IPAddress]$HostName).ToString()
        $Location = '{0}://[{1}]{2}' -f $Uri.Scheme, $HostName, $(if (-not $Uri.IsDefaultPort) { ":$($Uri.Port)" })
    }
    [PSCustomObject]@{ Mode = 'Http'; Location = $Location; Name = $HostName }
}
