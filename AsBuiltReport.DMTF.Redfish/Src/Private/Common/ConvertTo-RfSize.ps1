function ConvertTo-RfSize {
    <#
    .SYNOPSIS
        Formats a capacity in decimal units (GB, TB), as printed on drives.
    #>
    [CmdletBinding()]
    [OutputType([String])]
    param (
        [Parameter(Position = 0)]
        [AllowNull()]
        [Object] $Bytes
    )

    if ($null -eq $Bytes -or [double]$Bytes -le 0) {
        return
    }
    $Culture = Get-RfReportCulture
    if ([double]$Bytes -ge 999.5e9) {
        return [string]::Format($Culture, '{0:0.##} TB', [double]$Bytes / 1e12)
    }
    [string]::Format($Culture, '{0:0} GB', [double]$Bytes / 1e9)
}
