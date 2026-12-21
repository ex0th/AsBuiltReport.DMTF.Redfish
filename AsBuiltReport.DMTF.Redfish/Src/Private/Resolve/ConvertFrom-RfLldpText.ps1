function ConvertFrom-RfLldpText {
    <#
    .SYNOPSIS
        Returns readable LLDP values. iDRAC reports port names as hexadecimal bytes, e.g. 47:69:67 for Gig.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Position = 0)]
        [AllowNull()]
        [AllowEmptyString()]
        [String] $Value
    )

    if ([string]::IsNullOrWhiteSpace($Value) -or $Value -match '^(00:)*00$' -or $Value -eq 'Not Available') {
        return
    }
    # Six bytes are a MAC address and stay as they are.
    if ($Value -match '^[0-9A-Fa-f]{2}(:[0-9A-Fa-f]{2})+$' -and $Value.Split(':').Count -ne 6) {
        $Bytes = @($Value.Split(':') | ForEach-Object { [Convert]::ToInt32($_, 16) } | Where-Object { $_ -ne 0 })
        if (@($Bytes | Where-Object { $_ -lt 32 -or $_ -gt 126 }).Count -eq 0) {
            return (-join ($Bytes | ForEach-Object { [char]$_ }))
        }
    }
    $Value.Trim()
}
