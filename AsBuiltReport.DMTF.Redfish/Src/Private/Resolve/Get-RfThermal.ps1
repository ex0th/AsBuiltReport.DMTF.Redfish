function Get-RfThermal {
    <#
    .SYNOPSIS
        Returns the fans and temperature sensors of a chassis.
    .DESCRIPTION
        Uses the Thermal resource and, if a service no longer offers it, ThermalSubsystem and Sensors.
    #>
    [CmdletBinding()]
    param (
        [Parameter(Mandatory)] [Object] $Connection,
        [Parameter(Mandatory)] [Object] $Chassis,
        [Switch] $PreferSubsystem
    )

    $Thermal = $(if (-not $PreferSubsystem) { Get-RfResource -Connection $Connection -Uri (Get-RfValue $Chassis 'Thermal') })
    $Subsystem = $null
    $Fans = @(Get-RfValue $Thermal 'Fans' | Where-Object { $_ })
    $Temperatures = @(Get-RfValue $Thermal 'Temperatures' | Where-Object { $_ })
    if ($Fans.Count -eq 0) {
        $Subsystem = Get-RfResource -Connection $Connection -Uri (Get-RfValue $Chassis 'ThermalSubsystem')
        $Fans = @(Get-RfCollection -Connection $Connection -Uri (Get-RfValue $Subsystem 'Fans'))
    }

    $FanResult = foreach ($Item in $Fans) {
        if ((Get-RfValue $Item 'Status.State') -eq 'Absent') {
            continue
        }
        $Rpm = Get-RfValue $Item 'SpeedPercent.SpeedRPM'
        $Reading = Get-RfValue $Item 'Reading', 'SpeedPercent.Reading'
        $Unit = Get-RfValue $Item 'ReadingUnits'
        $Speed = $(if ($Rpm) {
                "$Rpm RPM"
            } elseif ($null -ne $Reading) {
                if ($Unit -eq 'RPM' -or [double]$Reading -gt 100) { "$Reading RPM" } else { "$Reading %" }
            })
        [PSCustomObject]@{
            Name = Get-RfValue $Item 'Name', 'FanName', 'Id'
            Speed = $Speed
            Health = Get-RfValue $Item 'Status.Health'
            State = Get-RfValue $Item 'Status.State'
        }
    }

    if ($Temperatures.Count -eq 0) {
        $Temperatures = @(Get-RfCollection -Connection $Connection -Uri (Get-RfValue $Chassis 'Sensors') |
                Where-Object { (Get-RfValue $_ 'ReadingType') -eq 'Temperature' })
    }
    $TemperatureResult = foreach ($Item in $Temperatures) {
        $Reading = Get-RfValue $Item 'ReadingCelsius', 'Reading'
        # Sensors of empty slots have no reading.
        if ((Get-RfValue $Item 'Status.State') -eq 'Absent' -or $null -eq $Reading) {
            continue
        }
        # 0 means that the vendor does not define a threshold.
        $Limits = foreach ($Path in @(, @('UpperThresholdNonCritical', 'Thresholds.UpperCaution.Reading')) + @(, @('UpperThresholdCritical', 'Thresholds.UpperCritical.Reading')) + @(, @('UpperThresholdFatal', 'Thresholds.UpperFatal.Reading'))) {
            $Limit = Get-RfValue $Item $Path
            $(if ($null -ne $Limit -and [double]$Limit -gt 0) { [double]$Limit } else { [double]::NaN })
        }
        $Warning, $Critical, $Fatal = $Limits
        # HPE names the caution threshold critical and the critical threshold fatal.
        if (Get-RfValue $Item 'Oem.Hpe') {
            $Warning = $Critical
            $Critical = $Fatal
        }
        [PSCustomObject]@{
            Name = Get-RfValue $Item 'Name', 'Id'
            Context = Get-RfValue $Item 'PhysicalContext'
            Reading = [double]$Reading
            Warning = $(if (-not [double]::IsNaN($Warning)) { $Warning })
            Critical = $(if (-not [double]::IsNaN($Critical)) { $Critical })
            Health = Get-RfValue $Item 'Status.Health'
            State = Get-RfValue $Item 'Status.State'
        }
    }
    [PSCustomObject]@{ Fans = @($FanResult); Temperatures = @($TemperatureResult) }
}
