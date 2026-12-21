function Write-RfTable {
    <#
    .SYNOPSIS
        Writes a PScribo table named '<title> - <object>' with the matching caption.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [Object[]] $InputObject,
        [Parameter(Mandatory)] [String] $Title,
        [String] $ObjectName = $RfObjectName,
        [Parameter(Mandatory)] [Int[]] $ColumnWidths,
        [Switch] $List
    )

    $TableParams = @{
        Name = "$Title - $ObjectName"
        List = [bool]$List
        ColumnWidths = $ColumnWidths
    }
    if ($Report.ShowTableCaptions) {
        $TableParams['Caption'] = "- $($TableParams.Name)"
    }
    $InputObject | Table @TableParams
}
