function Get-RfPower {
    <#
    .SYNOPSIS
        Returns the power supplies, the redundancy and the power consumption of a chassis.
    .DESCRIPTION
        Uses the Power resource and, if a service no longer offers it, the newer PowerSubsystem.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [Object] $Connection,
        [Parameter(Mandatory)] [Object] $Chassis,
        [Switch] $PreferSubsystem
    )

    $Power = $(if (-not $PreferSubsystem) { Get-RfResource -Connection $Connection -Uri (Get-RfValue $Chassis 'Power') })
    $Subsystem = $null
    $Supplies = @(Get-RfValue $Power 'PowerSupplies' | Where-Object { $_ })
    if ($Supplies.Count -eq 0) {
        $Subsystem = Get-RfResource -Connection $Connection -Uri (Get-RfValue $Chassis 'PowerSubsystem')
        $Supplies = @(Get-RfCollection -Connection $Connection -Uri (Get-RfValue $Subsystem 'PowerSupplies'))
    }
    $Result = foreach ($Item in $Supplies) {
        if ((Get-RfValue $Item 'Status.State') -eq 'Absent') {
            continue
        }
        $Bay = Get-RfValue $Item 'Oem.Hpe.BayNumber'
        $Output = Get-RfValue $Item 'PowerOutputWatts', 'LastPowerOutputWatts'
        if ($null -eq $Output) {
            $Metrics = Get-RfResource -Connection $Connection -Uri (Get-RfValue $Item 'Metrics')
            $Output = Get-RfValue $Metrics 'OutputPowerWatts.Reading'
        }
        [PSCustomObject]@{
            Name = $(if ($Bay) { "PSU $Bay" } else { ([string](Get-RfValue $Item 'Name', 'Id', 'MemberId')) -replace '\s+Status$', '' })
            Manufacturer = Get-RfValue $Item 'Manufacturer'
            Model = Get-RfValue $Item 'Model'
            PartNumber = Get-RfValue $Item 'SparePartNumber', 'PartNumber'
            SerialNumber = Get-RfValue $Item 'SerialNumber'
            Firmware = Get-RfValue $Item 'FirmwareVersion'
            CapacityWatts = Get-RfValue $Item 'PowerCapacityWatts', 'InputRanges.0.OutputWattage', 'InputRanges.0.CapacityWatts'
            OutputWatts = $Output
            Health = Get-RfValue $Item 'Status.Health'
            State = Get-RfValue $Item 'Status.State'
        }
    }

    $Groups = @(Get-RfValue $Power 'Redundancy' | Where-Object { $_ })
    if ($Groups.Count -eq 0) {
        $Groups = @(Get-RfValue $Subsystem 'PowerSupplyRedundancy' | Where-Object { $_ })
    }
    $Environment = $null
    if (-not (Get-RfValue $Power 'PowerControl')) {
        $Environment = Get-RfResource -Connection $Connection -Uri (Get-RfValue $Chassis 'EnvironmentMetrics')
    }
    [PSCustomObject]@{
        Supplies = @($Result)
        RedundancyMode = Get-RfValue $Groups[0] 'Mode', 'RedundancyType'
        RedundancyHealth = Get-RfValue $Groups[0] 'Status.Health'
        RedundancyState = Get-RfValue $Groups[0] 'Status.State'
        ConsumedWatts = $(if ($Environment) { Get-RfValue $Environment 'PowerWatts.Reading' } else { Get-RfValue $Power 'PowerControl.0.PowerConsumedWatts' })
        AverageWatts = Get-RfValue $Power 'PowerControl.0.PowerMetrics.AverageConsumedWatts'
        MaximumWatts = Get-RfValue $Power 'PowerControl.0.PowerMetrics.MaxConsumedWatts'
    }
}
