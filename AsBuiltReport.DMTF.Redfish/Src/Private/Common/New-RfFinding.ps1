function New-RfFinding {
    <#
    .SYNOPSIS
        Creates a health check finding.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Creates an object in memory only')]
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [String] $Finding,
        [ValidateSet('Critical', 'Warning')] [String] $Severity = 'Warning',
        [String] $Recommendation
    )

    [PSCustomObject]@{ Severity = $Severity; Finding = $Finding; Recommendation = $Recommendation }
}
