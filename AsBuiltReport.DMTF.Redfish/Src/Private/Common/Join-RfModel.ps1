function Join-RfModel {
    <#
    .SYNOPSIS
        Joins manufacturer and model, without repeating a manufacturer that the model already contains.
    #>
    [CmdletBinding()]
    [OutputType([String])]
    param (
        [Parameter(Position = 0)] [String] $Manufacturer,
        [Parameter(Position = 1)] [String] $Model
    )

    if ($Manufacturer -and $Model -and $Model.StartsWith($Manufacturer, [System.StringComparison]::OrdinalIgnoreCase)) {
        return $Model
    }
    (@($Manufacturer, $Model) | Where-Object { $_ }) -join ' '
}
