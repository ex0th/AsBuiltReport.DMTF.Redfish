function Get-RfReportCulture {
    <#
    .SYNOPSIS
        Returns the culture of the report language, so that numbers match the language of the report.
    #>
    [CmdletBinding()]
    [OutputType([System.Globalization.CultureInfo])]
    param ()

    $Name = $(if ($reportTranslate -and $reportTranslate.RfCommon.Culture) { $reportTranslate.RfCommon.Culture } else { 'en-US' })
    [System.Globalization.CultureInfo]::GetCultureInfo($Name)
}
