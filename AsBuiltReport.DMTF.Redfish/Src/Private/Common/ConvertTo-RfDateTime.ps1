function ConvertTo-RfDateTime {
    <#
    .SYNOPSIS
        Returns a UTC timestamp as text (yyyy-MM-dd HH:mm). Placeholders such as 0000-00-00 return nothing.
    .DESCRIPTION
        PowerShell 7 converts JSON timestamps to DateTime, Windows PowerShell 5.1 leaves them as text.
    #>
    [CmdletBinding()]
    [OutputType([String])]
    param (
        [Parameter(Position = 0)]
        [AllowNull()]
        [Object] $Value,

        [Switch] $DateOnly
    )

    if ($null -eq $Value) {
        return
    }
    $Culture = [System.Globalization.CultureInfo]::InvariantCulture
    if ($Value -is [DateTime]) {
        $Date = $(if ($Value.Kind -eq 'Local') { $Value.ToUniversalTime() } else { $Value })
    } else {
        # iDRAC writes certificate dates without leading zeros, e.g. 2034-9-26T07:40:00+00:00.
        if ([string]$Value -match '^(\d{4})-(\d{1,2})-(\d{1,2})(.*)$') {
            $Value = '{0}-{1}-{2}{3}' -f $Matches[1], $Matches[2].PadLeft(2, '0'), $Matches[3].PadLeft(2, '0'), $Matches[4]
        }
        # iDRAC writes 00:00:00Z for unknown dates, which would be read as today.
        if ([string]$Value -notmatch '^\d{4}-\d{2}-\d{2}') {
            return
        }
        $Offset = [DateTimeOffset]::MinValue
        if (-not [DateTimeOffset]::TryParse([string]$Value, $Culture, [System.Globalization.DateTimeStyles]::AssumeUniversal, [ref]$Offset)) {
            return
        }
        $Date = $Offset.UtcDateTime
    }
    # Controllers without a set clock start at 1970.
    if ($Date.Year -le 1970) {
        return
    }
    $Date.ToString($(if ($DateOnly) { 'yyyy-MM-dd' } else { 'yyyy-MM-dd HH:mm' }), $Culture)
}
