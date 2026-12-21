function Get-RfResource {
    <#
    .SYNOPSIS
        Reads one Redfish resource by its URI or link object. Returns nothing if it does not exist.
    .DESCRIPTION
        Every resource is read once per target. A resource that cannot be read is noted in the Errors list of the
        connection and does not stop the report.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)]
        [Object] $Connection,

        [AllowNull()]
        [Object] $Uri
    )

    if ($null -ne $Uri -and $Uri -isnot [string]) {
        $Uri = Get-RfValue $Uri '@odata.id'
    }
    if ([string]::IsNullOrWhiteSpace([string]$Uri)) {
        return
    }
    $Uri = [string]$Uri
    if ($Connection.Cache.ContainsKey($Uri)) {
        return $Connection.Cache[$Uri]
    }

    $Resource = $null
    try {
        # A fragment points into another resource, e.g. /Storage/1#/StorageControllers/0.
        $Path = $Uri.Split('#')[0]
        if ($Connection.Mode -eq 'Folder') {
            $Segments = @($Path.Split('?')[0].Trim('/').Split('/') | Where-Object { $_ })
            if ($Segments -contains '..') {
                throw "Invalid resource path '$Uri'."
            }
            # ':' is not allowed in Windows folder names, mockups replace it with %3A.
            foreach ($Variant in @(, $Segments) + @(, @($Segments | ForEach-Object { $_.Replace(':', '%3A') }))) {
                $File = [System.IO.Path]::Combine([string[]](@($Connection.Location) + $Variant + @('index.json')))
                if ([System.IO.File]::Exists($File)) {
                    $Connection.RequestCount++
                    $Resource = [System.IO.File]::ReadAllText($File) | ConvertFrom-Json
                    break
                }
            }
        } else {
            $Response = Invoke-RfRequest -Connection $Connection -Uri $Path
            if ($Response.StatusCode -eq 200) {
                $Resource = $Response.Content | ConvertFrom-Json
            } elseif ($Response.StatusCode -ne 404) {
                $Connection.Errors.Add("${Uri}: HTTP $($Response.StatusCode)")
            }
        }
    } catch {
        $Connection.Errors.Add("${Uri}: $($_.Exception.Message)")
    }
    $Connection.Cache[$Uri] = $Resource
    $Resource
}
