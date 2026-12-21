# AsBuiltReport.DMTF.Redfish (prototype)

Documents server hardware through the Redfish API of the management controller. One module for HPE iLO, Dell iDRAC, Lenovo XClarity Controller (XCC) and other Redfish services. Read-only, no vendor PowerShell module required.

> **Status:** prototype 0.1.0. The name and the multi-vendor approach have not been agreed with the AsBuiltReport organisation yet.

## Tested with

| Controller | Source | Result |
|---|---|---|
| HPE iLO 5 (Gen10, Gen10 Plus) | captures of two servers | all chapters |
| Dell iDRAC9 (R740), iDRAC10 (R770) | captures | all chapters |
| Lenovo XCC (SR630 V2) | capture | all chapters |
| Supermicro | captures of two servers | standard chapters only |
| HPE iLO 6, iLO 7, Lenovo XCC2/XCC3, Cisco CIMC | - | not tested |

## Requirements

- Windows PowerShell 5.1 (.NET Framework 4.7.1 or later) or PowerShell 7
- AsBuiltReport.Core 1.6.5 or later
- HTTPS access to the controller and an account with read access

## Usage

```powershell
# Copy the inner folder AsBuiltReport.DMTF.Redfish to a folder of $env:PSModulePath, then:
$Credential = Get-Credential
New-AsBuiltReport -Report DMTF.Redfish -Target '192.0.2.10' -Credential $Credential -Format Html,Word -EnableHealthCheck -OutputFolderPath 'C:\Reports'

# Create a configuration file to change the options and InfoLevels
New-AsBuiltReportConfig -Report DMTF.Redfish -FolderPath 'C:\Reports'
```

All targets of a run use the same credential. A folder with a Redfish mockup (`redfish\v1\index.json`) works as a target as well. Use this for servers that cannot be reached; the credential is ignored, but AsBuiltReport.Core asks for one.

## Options

| Option | Default | Description |
|---|---|---|
| SkipCertificateCheck | true | Accepts self-signed certificates. Set it to false if the controllers have trusted certificates, otherwise the identity of the controller is not verified before the password is sent. |
| TimeoutSec | 60 | Timeout per request |
| UseExpand | true | Reads collections with one request where the controller supports it |
| ShowEmptyDimmSlots | false | Lists empty memory slots |
| LogEntries | 20 | Newest critical and warning entries per log |

InfoLevel 2 adds disabled management interfaces, all temperature sensors and chipset PCIe devices. License keys, audit logs and lifecycle logs are never documented.

## Structure

| Folder | Content |
|---|---|
| `Src/Private/Redfish` | Login, requests, paging, vendor detection |
| `Src/Private/Resolve` | Vendor-neutral data model |
| `Src/Private/Oem` | Vendor-specific sources (HPE Smart Array) |
| `Src/Private/Report` | Report sections |
| `Tests` | Pester tests with captures of real servers, no network needed |

## Known limits

- One credential per run
- No BIOS settings, RAID cache batteries or SNMP configuration yet
- Servers with several systems (blade chassis) are not tested

## Credits

Martin Cooper (@mc1903) for AsBuiltReport.HPE.iLO, the model for the chapters. Iain Brighton (@iainbrighton) for PScribo.
