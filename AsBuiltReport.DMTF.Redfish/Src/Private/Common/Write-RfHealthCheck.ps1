function Write-RfHealthCheck {
    <#
    .SYNOPSIS
        Writes the findings of a section and records them for the Health Check Summary.
    .DESCRIPTION
        Finding objects have the properties Severity, Finding and Recommendation.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [String] $Area,
        [AllowNull()] [AllowEmptyCollection()] [Object[]] $Finding
    )

    $Items = @($Finding | Where-Object { $_ })
    if ($Items.Count -eq 0) {
        return
    }
    Paragraph $reportTranslate.RfCommon.HealthCheck -Bold -Underline
    BlankLine
    foreach ($Item in $Items) {
        $RfFindings.Add([PSCustomObject]@{ Area = $Area; Severity = $Item.Severity; Finding = $Item.Finding; Recommendation = $Item.Recommendation })
        Paragraph ((@($Item.Finding, $Item.Recommendation) | Where-Object { $_ }) -join ' ')
        BlankLine
    }
}
