<p align="center">
    <a href="https://www.asbuiltreport.com/">
        <img src=".github/assets/AsBuiltReport.DMTF.Redfish.png" alt="AsBuiltReport.DMTF.Redfish" width="880"></a>
</p>
<p align="center">
    <a href="https://github.com/ex0th/AsBuiltReport.DMTF.Redfish/graphs/commit-activity" alt="GitHub Last Commit">
        <img src="https://img.shields.io/github/last-commit/ex0th/AsBuiltReport.DMTF.Redfish/master.svg" /></a>
    <a href="https://raw.githubusercontent.com/ex0th/AsBuiltReport.DMTF.Redfish/master/LICENSE" alt="GitHub License">
        <img src="https://img.shields.io/github/license/ex0th/AsBuiltReport.DMTF.Redfish.svg" /></a>
    <a href="https://github.com/ex0th/AsBuiltReport.DMTF.Redfish/graphs/contributors" alt="GitHub Contributors">
        <img src="https://img.shields.io/github/contributors/ex0th/AsBuiltReport.DMTF.Redfish.svg?color=012456"/></a>
</p>

## <img src="https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/section-icons/in-development.svg" alt="" width="24" height="24" align="top"> THIS ASBUILTREPORT MODULE IS CURRENTLY IN DEVELOPMENT AND MIGHT NOT YET BE FUNCTIONAL

> [!NOTE]
> This is a prototype in a personal repository. The module is not part of the AsBuiltReport organisation and not in the PowerShell Gallery. The name and the multi-vendor approach have the support of the AsBuiltReport maintainer, see [discussion #29](https://github.com/orgs/AsBuiltReport/discussions/29).

DMTF Redfish As Built Report is a PowerShell module which works in conjunction with [AsBuiltReport.Core](https://github.com/AsBuiltReport/AsBuiltReport.Core).

[AsBuiltReport](https://github.com/AsBuiltReport/AsBuiltReport) is an open-sourced community project which utilises PowerShell to produce as-built documentation in multiple document formats for multiple vendors and technologies.

Please refer to the AsBuiltReport [website](https://www.asbuiltreport.com) for more detailed information about this project.

The report documents server hardware through the Redfish API of the management controller: one module for HPE iLO, Dell iDRAC, Lenovo XClarity Controller (XCC) and other Redfish services. It needs no vendor PowerShell module and is **read-only**: apart from opening and closing its own login session, it changes nothing on the controller.

# <img src="https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/section-icons/getting-started.svg" alt="" width="28" height="28" align="top"> Getting Started
Below are the instructions on how to install, configure and generate a DMTF Redfish As Built report.

## <img src="https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/section-icons/supported-versions.svg" alt="" width="24" height="24" align="top"> Supported Versions

| Controller | Tested with | Result |
|---|---|---|
| HPE iLO 5 (Gen10, Gen10 Plus) | captures of two servers | all chapters |
| Dell iDRAC9 | live server (R740xd, firmware 7.00), capture (R740) | all chapters |
| Dell iDRAC10 (R770) | capture | all chapters |
| Lenovo XCC (SR630 V2) | capture | all chapters |
| Supermicro | captures of two servers | standard chapters only |
| Dell iDRAC8, HPE iLO 6 and iLO 7, Lenovo XCC2 and XCC3, Cisco CIMC | - | not tested |

Captures are saved Redfish responses of real servers. Live tests so far cover one Dell server only.

### PowerShell
This report is compatible with the following PowerShell versions;

| Windows PowerShell 5.1 |    PowerShell 7    |
|:----------------------:|:------------------:|
|   :white_check_mark:   | :white_check_mark: |

Windows PowerShell 5.1 needs .NET Framework 4.7.1 or later.

## <img src="https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/section-icons/language-support.svg" alt="" width="24" height="24" align="top"> Language Support
The DMTF Redfish As Built Report supports the following languages;

- English (US) (Default)
- German (Germany)

The language is selected with `Report.Language` in the report configuration (`en-US` or `de-DE`).

## <img src="https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/section-icons/system-requirements.svg" alt="" width="24" height="24" align="top"> System Requirements
Windows PowerShell 5.1 or PowerShell 7, and the following PowerShell module are required for generating a DMTF Redfish As Built Report.

- [AsBuiltReport.Core Module](https://www.powershellgallery.com/packages/AsBuiltReport.Core/) 1.6.5 or later

The reporting machine needs HTTPS access to the management controllers.

### <img src="https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/section-icons/required-privileges.svg" alt="" width="20" height="20" align="top"> Required Privileges
An account of the management controller with login and read access. This has only been tested with an administrator account so far; sections that the account may not read are missing in the report. All targets of a run use the same credential.

## <img src="https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/section-icons/module-installation.svg" alt="" width="24" height="24" align="top"> Module Installation

### PowerShell
The module is not in the PowerShell Gallery yet. Install the required module from there, then follow the steps under GitHub.

```powershell
# Install
Install-Module -Name AsBuiltReport.Core -Scope CurrentUser

# Update
Update-Module -Name AsBuiltReport.Core
```

### GitHub

1. Download the [code package](https://github.com/ex0th/AsBuiltReport.DMTF.Redfish/archive/refs/heads/master.zip) from GitHub and extract it.
2. Copy the inner folder `AsBuiltReport.DMTF.Redfish`, the one that contains the `.psd1` file, to a path that is set in `$env:PSModulePath`.
3. Unblock the downloaded files:
    ```powershell
    Get-ChildItem -Path (Get-Module -Name AsBuiltReport.DMTF.Redfish -ListAvailable).ModuleBase -Recurse -File | Unblock-File
    ```
4. Close and reopen the PowerShell terminal window.

## <img src="https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/section-icons/configuration.svg" alt="" width="24" height="24" align="top"> Configuration

The DMTF Redfish As Built Report utilises a JSON file to allow configuration of report information, options, detail and healthchecks.

> [!IMPORTANT]
> Please remember to generate a new report JSON configuration file after each module update to ensure the report functions correctly.

A DMTF Redfish report configuration file can be generated by executing the following command;
```powershell
New-AsBuiltReportConfig -Report DMTF.Redfish -FolderPath <User specified folder> -Filename <Optional>
```

All report settings can then be configured via the JSON file.

### Report
The **Report** schema provides configuration of the DMTF Redfish report information.

| Sub-Schema          | Setting      | Default                                                                            | Description                                                                                     |
|---------------------|--------------|------------------------------------------------------------------------------------|-------------------------------------------------------------------------------------------------|
| Name                | User defined | Server Hardware As Built Report | The name of the As Built Report                                                                 |
| Version             | User defined | 1.0                                                                                | The report version                                                                              |
| Status              | User defined | Released                                                                           | The report release status                                                                       |
| Language            | User defined | en-US                                                                              | The default report language. `en-US` and `de-DE` are available |
| ShowCoverPageImage  | true / false | true                                                                               | Toggle to enable/disable the display of the cover page image                                    |
| ShowTableOfContents | true / false | true                                                                               | Toggle to enable/disable table of contents                                                      |
| ShowHeaderFooter    | true / false | true                                                                               | Toggle to enable/disable document headers & footers                                             |
| ShowTableCaptions   | true / false | true                                                                               | Toggle to enable/disable table captions/numbering                                               |

### Options
The **Options** schema allows certain options within the report to be toggled on or off.

| Sub-Schema | Setting | Default | Description |
|---|---|---|---|
| SkipCertificateCheck | true / false | true | Accepts self-signed certificates. Set it to false if the controllers have trusted certificates, otherwise the identity of the controller is not verified before the password is sent |
| TimeoutSec | Integer | 60 | Timeout per request in seconds |
| UseExpand | true / false | true | Reads collections with one request where the controller supports it |
| ShowEmptyDimmSlots | true / false | false | Lists empty memory slots |
| LogEntries | Integer | 20 | Newest critical and warning entries per log |

### InfoLevel
The **InfoLevel** schema allows configuration of each section of the report at a granular level. The following sections can be set.

The levels are defined for all AsBuiltReport modules. This module uses 0, 1 and 2; higher values give the same result as 2.

| Setting | InfoLevel         | Description                                                                                         |
|:-------:|-------------------|-----------------------------------------------------------------------------------------------------|
|    0    | Disabled          | Does not collect or display any information                                                         |
|    1    | Enabled / Summary | Provides summarised information for a collection of objects                                         |
|    2    | Adv Summary       | Provides condensed, detailed information for a collection of objects                                |
|    3    | Detailed          | Provides detailed information for individual objects                                                |
|    4    | Adv Detailed      | Provides detailed information for individual objects, as well as information for associated objects |
|    5    | Comprehensive     | Provides comprehensive information for individual objects, such as advanced configuration settings  |

| Sub-Schema | Default | Level 1 | Added in level 2 |
|---|:---:|---|---|
| System | 1 | Model, serial number, BIOS, Secure Boot, TPM, health | |
| Manager | 1 | Firmware, management network, network services, licenses | Disabled network interfaces |
| ManagerConfig | 1 | Network settings, user accounts, directory services, SNMP, SMTP, alert destinations, TLS, HTTPS certificate | |
| Processor | 1 | Processors | |
| Memory | 1 | Memory modules | |
| Storage | 1 | Controllers, drives, volumes | |
| Network | 1 | Adapters, ports, LLDP neighbours | |
| PCIe | 1 | PCIe devices | Chipset devices |
| Power | 1 | Power supplies, redundancy, consumption | |
| Cooling | 1 | Fans, inlet, exhaust and processor temperatures, every sensor that is not OK | All temperature sensors |
| Firmware | 1 | Installed firmware versions | |
| Logs | 1 | Hardware logs with the newest critical and warning entries | |

License keys, passwords, password hashes, SNMP communities, audit logs and lifecycle logs are never documented. User names are part of the report; set `ManagerConfig` to 0 to leave them out.

### Healthcheck
The **Healthcheck** schema is used to toggle health checks on or off. The checks run with `-EnableHealthCheck`; all findings are listed in the section Health Check Summary.

#### System
| Sub-Schema | Setting | Default | Description | Highlight |
|---|---|---|---|---|
| Health | true / false | true | Health of the server as reported by the controller | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Critical<br>![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Warning |
| SecureBoot | true / false | true | Secure Boot is disabled | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Warning |

#### Manager
| Sub-Schema | Setting | Default | Description | Highlight |
|---|---|---|---|---|
| InsecureServices | true / false | true | Telnet or IPMI over LAN is enabled | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Warning |
| LicenseExpiration | true / false | true | A license has expired or expires within 60 days | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Warning |

#### ManagerConfig
| Sub-Schema | Setting | Default | Description | Highlight |
|---|---|---|---|---|
| SnmpCommunity | true / false | true | SNMP is enabled with the community public or private | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Warning |
| AlertDestination | true / false | true | The controller sends alerts to no destination | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Warning |
| TlsVersion | true / false | true | The web server accepts TLS 1.0 or 1.1 | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Warning |
| CertificateExpiration | true / false | true | The HTTPS certificate has expired or expires within 60 days | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Warning |

#### Processor
| Sub-Schema | Setting | Default | Description | Highlight |
|---|---|---|---|---|
| Health | true / false | true | Processor is not OK | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Critical<br>![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Warning |

#### Memory
| Sub-Schema | Setting | Default | Description | Highlight |
|---|---|---|---|---|
| Health | true / false | true | Memory module is not OK | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Critical<br>![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Warning |

#### Storage
| Sub-Schema | Setting | Default | Description | Highlight |
|---|---|---|---|---|
| ControllerHealth | true / false | true | Storage controller is not OK | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Critical<br>![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Warning |
| DriveHealth | true / false | true | Drive is not OK or a failure is predicted | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Critical<br>![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Warning |
| DriveLife | true / false | true | Drive has 10 % or less remaining life | ![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Warning |
| VolumeHealth | true / false | true | Volume is not OK | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Critical<br>![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Warning |

#### Network
| Sub-Schema | Setting | Default | Description | Highlight |
|---|---|---|---|---|
| Health | true / false | true | Network adapter is not OK | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Critical<br>![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Warning |

#### Power
| Sub-Schema | Setting | Default | Description | Highlight |
|---|---|---|---|---|
| Health | true / false | true | Power supply is not OK | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Critical<br>![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Warning |
| Redundancy | true / false | true | Power supplies are not redundant | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Critical<br>![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Warning |

#### Cooling
| Sub-Schema | Setting | Default | Description | Highlight |
|---|---|---|---|---|
| Health | true / false | true | Fan or temperature sensor is not OK | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Critical<br>![Warning](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FFF4C7.svg) Warning |

#### Logs
| Sub-Schema | Setting | Default | Description | Highlight |
|---|---|---|---|---|
| OpenEvents | true / false | true | Critical log entry that is not marked as repaired | ![Critical](https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/highlight-swatches/FEDDD7.svg) Critical |

## <img src="https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/section-icons/examples.svg" alt="" width="24" height="24" align="top"> Examples

```powershell
# Document one server in HTML and Word format with health checks
$Credential = Get-Credential
New-AsBuiltReport -Report DMTF.Redfish -Target 'ilo01.example.com' -Credential $Credential -Format Html,Word -EnableHealthCheck -OutputFolderPath 'C:\Reports'

# Document several servers in one report with a custom configuration
New-AsBuiltReport -Report DMTF.Redfish -Target '192.0.2.10','192.0.2.11' -Credential $Credential -Format Word -ReportConfigFilePath 'C:\Reports\AsBuiltReport.DMTF.Redfish.json' -OutputFolderPath 'C:\Reports'

# Use a Redfish mockup folder (redfish\v1\index.json) of a server that cannot be reached.
# The credential is ignored, but AsBuiltReport.Core asks for one.
New-AsBuiltReport -Report DMTF.Redfish -Target 'C:\Mockups\Server01' -Credential $Credential -Format Html -OutputFolderPath 'C:\Reports'
```

## <img src="https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/section-icons/sample-reports.svg" alt="" width="24" height="24" align="top"> Sample Reports
Sample reports in Word, HTML and Text format are in the [Samples](Samples) folder.

## <img src="https://raw.githubusercontent.com/AsBuiltReport/.github/main/assets/section-icons/known-issues.svg" alt="" width="24" height="24" align="top"> Known Issues
- One credential per run. Servers with different credentials need separate runs.
- BIOS settings and RAID cache batteries are not documented yet.
- The controller configuration is complete for iDRAC only. Other controllers show what their Redfish service reports, e.g. no TLS versions on Lenovo XCC.
- Servers with several systems, such as blade chassis, are not tested.

## Development

| Folder | Content |
|---|---|
| `Src/Private/Report` | One function per report section |
| `Src/Private/Redfish` | Login, requests, paging, vendor detection |
| `Src/Private/Resolve` | Vendor-neutral data model |
| `Src/Private/Oem` | Vendor-specific sources (HPE Smart Array) |
| `Src/Private/Common` | Formatting, tables, health checks |
| `Tests` | Pester tests with captures of real servers, no network needed. Run them with `.\Tests\Invoke-Tests.ps1` |

## Credits
Martin Cooper ([@mc1903](https://github.com/mc1903)) for AsBuiltReport.HPE.iLO, the model for the chapters. Iain Brighton ([@iainbrighton](https://github.com/iainbrighton)) for PScribo.
