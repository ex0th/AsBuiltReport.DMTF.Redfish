@{
    RootModule = 'AsBuiltReport.DMTF.Redfish.psm1'
    ModuleVersion = '0.1.0'
    CompatiblePSEditions = @('Desktop', 'Core')
    GUID = '7c0f2f0e-5a0b-4c55-9a53-2f2b0d6c1e47'
    Author = 'Silas Süßmilch'
    CompanyName = 'Unknown'
    Copyright = '(c) Silas Süßmilch. All rights reserved.'
    Description = 'A PowerShell module to generate an as built report on server hardware through the Redfish API of the management controller (HPE iLO, Dell iDRAC, Lenovo XClarity Controller and others).'
    PowerShellVersion = '5.1'
    RequiredModules = @(
        @{
            ModuleName = 'AsBuiltReport.Core'
            ModuleVersion = '1.6.5'
        }
    )
    FunctionsToExport = @('Invoke-AsBuiltReport.DMTF.Redfish')
    CmdletsToExport = @()
    VariablesToExport = @()
    AliasesToExport = @()
    PrivateData = @{
        PSData = @{
            Tags = @('AsBuiltReport', 'Report', 'Redfish', 'BMC', 'HPE', 'iLO', 'Dell', 'iDRAC', 'Lenovo', 'XClarity', 'XCC', 'Server', 'Hardware', 'Documentation', 'PScribo', 'PSEdition_Desktop', 'PSEdition_Core', 'Windows', 'Linux', 'MacOS')
            Prerelease = 'prototype1'
        }
    }
}
