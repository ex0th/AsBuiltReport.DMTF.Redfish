function ConvertTo-RfStatus {
    <#
    .SYNOPSIS
        Returns the health of a component, or its state if the controller reports no health.
    #>
    [CmdletBinding()]
    [OutputType([String])]
    param (
        [AllowNull()] [Object] $InputObject
    )

    if (-not $InputObject) {
        return '--'
    }
    if ($InputObject.Health) {
        return (ConvertTo-RfText $InputObject.Health -Label)
    }
    ConvertTo-RfText (Get-RfValue $InputObject 'State') -Label
}
