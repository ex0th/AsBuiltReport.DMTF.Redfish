function Get-RfLog {
    <#
    .SYNOPSIS
        Returns the hardware logs with number of entries by severity and the newest critical and warning entries.
    .DESCRIPTION
        Reads the hardware logs only (IML, SEL, platform and active log). Audit and lifecycle logs contain user names
        and addresses and are left out.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [Object] $Connection,
        [Parameter(Mandatory)] [Object] $System,
        [AllowNull()] [Object] $Manager,
        [Int] $Limit = 1000
    )

    $Seen = New-Object -TypeName System.Collections.Generic.HashSet[String]
    foreach ($Owner in @($System, $Manager)) {
        foreach ($Service in @(Get-RfCollection -Connection $Connection -Uri (Get-RfValue $Owner 'LogServices'))) {
            $Id = Get-RfValue $Service 'Id'
            if ($Id -notmatch '^(IML|SEL|ActiveLog|PlatformLog|FaultList|Log1|EventLog)$' -or -not $Seen.Add([string](Get-RfValue $Service '@odata.id'))) {
                continue
            }
            $Entries = @(Get-RfCollection -Connection $Connection -Uri (Get-RfValue $Service 'Entries') -Limit $Limit | ForEach-Object {
                    $Severity = Get-RfValue $_ 'Severity', 'MessageSeverity'
                    [PSCustomObject]@{
                        Log = $Id
                        Created = ConvertTo-RfDateTime (Get-RfValue $_ 'Created')
                        Severity = $(if ($Severity) { $Severity } else { 'OK' })
                        Message = Get-RfValue $_ 'Message'
                        # HPE marks solved IML events as repaired.
                        Repaired = ((Get-RfValue $_ 'Oem.Hpe.Repaired') -eq $true)
                    }
                })
            if ($Entries.Count -eq 0) {
                continue
            }
            [PSCustomObject]@{
                Name = $Id
                Count = $Entries.Count
                Truncated = ($Entries.Count -ge $Limit)
                Critical = @($Entries | Where-Object { $_.Severity -eq 'Critical' }).Count
                Warning = @($Entries | Where-Object { $_.Severity -eq 'Warning' }).Count
                Entries = $Entries
            }
        }
    }
}
