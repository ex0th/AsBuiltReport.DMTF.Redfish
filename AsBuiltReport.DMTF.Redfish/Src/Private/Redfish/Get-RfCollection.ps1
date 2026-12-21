function Get-RfCollection {
    <#
    .SYNOPSIS
        Reads all members of a Redfish collection.
    .DESCRIPTION
        Reads the members with one request if the service supports $expand, otherwise one by one. Follows the
        paging links. An array of links (e.g. Drives) is read like a collection.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)]
        [Object] $Connection,

        [AllowNull()]
        [Object] $Uri,

        # Upper limit for large collections such as logs; 0 reads all members.
        [Int] $Limit = 0
    )

    $Members = New-Object -TypeName System.Collections.Generic.List[Object]
    if ($Uri -is [System.Collections.IEnumerable] -and $Uri -isnot [string]) {
        foreach ($Item in $Uri) {
            $Members.Add($Item)
        }
    } else {
        if ($null -ne $Uri -and $Uri -isnot [string]) {
            $Uri = Get-RfValue $Uri '@odata.id'
        }
        $Page = [string]$Uri
        if (-not $Page) {
            return
        }
        $Collection = $null
        if ($Connection.ExpandQuery) {
            $ErrorCount = $Connection.Errors.Count
            $Collection = Get-RfResource -Connection $Connection -Uri ('{0}?{1}' -f $Page.TrimEnd('/'), $Connection.ExpandQuery)
            if (-not $Collection -and $Connection.Errors.Count -gt $ErrorCount) {
                # Not every collection supports $expand; the plain request below decides whether there is an error.
                $Connection.Errors.RemoveRange($ErrorCount, $Connection.Errors.Count - $ErrorCount)
            }
        }
        if (-not $Collection) {
            $Collection = Get-RfResource -Connection $Connection -Uri $Page
        }
        $Visited = New-Object -TypeName System.Collections.Generic.HashSet[String]
        while ($Collection) {
            foreach ($Item in @($Collection.Members | Where-Object { $null -ne $_ })) {
                $Members.Add($Item)
            }
            $Next = Get-RfValue $Collection 'Members@odata.nextLink' -Literal
            if (-not $Next -or -not $Visited.Add([string]$Next) -or ($Limit -gt 0 -and $Members.Count -ge $Limit)) {
                break
            }
            $Collection = Get-RfResource -Connection $Connection -Uri ([string]$Next)
        }
    }

    $Count = 0
    foreach ($Item in $Members) {
        if ($Limit -gt 0 -and $Count -ge $Limit) {
            break
        }
        $Count++
        # Members without own properties are links.
        if (@($Item.PSObject.Properties | Where-Object { $_.Name -notlike '@odata.*' }).Count -eq 0) {
            $Item = Get-RfResource -Connection $Connection -Uri $Item
        }
        if ($Item) {
            $Item
        }
    }
}
