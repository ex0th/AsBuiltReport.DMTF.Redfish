function Get-RfHealthFinding {
    <#
    .SYNOPSIS
        Creates one finding per severity for all components whose health is not OK.
    #>
    [CmdletBinding()]
    param (
        [AllowNull()] [AllowEmptyCollection()] [Object[]] $InputObject,
        # Property with the name of the component.
        [String] $Property = 'Name',
        # Text with {0} = names and {1} = health.
        [Parameter(Mandatory)] [String] $Text,
        [String] $Recommendation
    )

    foreach ($Severity in 'Critical', 'Warning') {
        $Items = @($InputObject | Where-Object { $_ -and $_.Health -eq $Severity })
        if ($Items.Count -gt 0) {
            New-RfFinding -Severity $Severity -Finding ($Text -f (@($Items | ForEach-Object { $_.$Property }) -join ', '), (ConvertTo-RfText $Severity -Label)) -Recommendation $Recommendation
        }
    }
}
