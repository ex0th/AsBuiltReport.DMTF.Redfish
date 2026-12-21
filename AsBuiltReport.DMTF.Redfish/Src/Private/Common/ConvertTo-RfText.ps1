function ConvertTo-RfText {
    <#
    .SYNOPSIS
        Formats a value for a table: translated booleans and status values, lists separated by comma, -- if empty.
    #>
    [CmdletBinding()]
    [OutputType([String])]
    param (
        [Parameter(Position = 0)]
        [AllowNull()]
        [Object] $Value,

        # Translates status and enumeration values.
        [Switch] $Label
    )

    $Common = $(if ($reportTranslate) { $reportTranslate.RfCommon })
    if ($null -eq $Value) {
        return '--'
    }
    if ($Value -is [bool]) {
        $Key = $(if ($Value) { 'Yes' } else { 'No' })
        return $(if ($Common -and $Common[$Key]) { $Common[$Key] } else { $Key })
    }
    $Items = @(@($Value) | Where-Object { -not [string]::IsNullOrWhiteSpace([string]$_) } | ForEach-Object {
            if ($_ -is [double] -or $_ -is [decimal] -or $_ -is [single]) {
                $_.ToString('0.##', (Get-RfReportCulture))
            } elseif ($Label -and $Common -and $Common["State$_"]) {
                [string]$Common["State$_"]
            } else {
                ([string]$_).Trim()
            }
        })
    if ($Items.Count -eq 0) {
        return '--'
    }
    $Items -join ', '
}
