function Resolve-RfVendor {
    <#
    .SYNOPSIS
        Detects the vendor of a Redfish service: HPE, Dell, Lenovo, Cisco, Supermicro or Other.
    #>
    [CmdletBinding()]
    [OutputType([String])]
    param (
        [AllowNull()]
        [Object] $Root,

        # Manufacturer of the system, used if the service root does not name the vendor.
        [String] $Manufacturer
    )

    $OemKeys = $(if ($Root -and $Root.PSObject.Properties['Oem'] -and $Root.Oem) { @($Root.Oem.PSObject.Properties | ForEach-Object { $_.Name }) } else { @() })
    $Text = (@((Get-RfValue $Root 'Vendor'), (Get-RfValue $Root 'Product')) + $OemKeys + @($Manufacturer) | Where-Object { $_ }) -join ' '
    switch -Regex ($Text) {
        '\b(HPE|Hpe|HP|Hewlett)\b|ProLiant' { return 'HPE' }
        '\bDell\b' { return 'Dell' }
        '\bLenovo\b' { return 'Lenovo' }
        '\bCisco\b' { return 'Cisco' }
        '\bSuper ?micro\b|\bSMCI?\b' { return 'Supermicro' }
    }
    'Other'
}
