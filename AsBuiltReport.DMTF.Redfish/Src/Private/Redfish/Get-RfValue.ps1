function Get-RfValue {
    <#
    .SYNOPSIS
        Returns the first non-empty value of one or more property paths, e.g. 'Status.Health'.
    .DESCRIPTION
        Vendors fill different properties for the same information. Missing properties return nothing instead of an
        error, also in strict mode. A number in the path selects an array item. '@odata.id' is one path segment.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Position = 0)]
        [AllowNull()]
        [Object] $InputObject,

        [Parameter(Mandatory, Position = 1)]
        [String[]] $Path,

        # The path is one property name that contains dots.
        [Switch] $Literal
    )

    foreach ($Item in $Path) {
        $Current = $InputObject
        $Segments = $(if ($Literal) { @($Item) } else { @($Item.Replace('@odata.', '@odata~').Split('.') | ForEach-Object { $_.Replace('@odata~', '@odata.') }) })
        foreach ($Segment in $Segments) {
            if ($null -eq $Current) {
                break
            }
            if ($Segment -match '^\d+$') {
                $Array = @($Current)
                $Current = $(if ([int]$Segment -lt $Array.Count) { $Array[[int]$Segment] } else { $null })
                continue
            }
            $Property = $Current.PSObject.Properties[$Segment]
            $Current = $(if ($Property) { $Property.Value } else { $null })
        }
        if ($null -ne $Current -and -not ($Current -is [string] -and [string]::IsNullOrWhiteSpace($Current))) {
            if ($Current -is [string]) {
                return $Current.Trim()
            }
            return $Current
        }
    }
}
