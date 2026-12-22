# culture = 'en-US'
@{

RfCommon = ConvertFrom-StringData @'
    Culture = en-US
    Yes = Yes
    No = No
    StateOK = OK
    StateWarning = Warning
    StateCritical = Critical
    StateEnabled = Enabled
    StateDisabled = Disabled
    StateAbsent = Absent
    StateOn = On
    StateOff = Off
    StateUp = Up
    StateDown = Down
    StateStatic = Static
    StatePerpetual = Perpetual
    StateProduction = Production
    StateTrial = Trial
    HealthCheck = Health Check:
    HardwareBP = Check the hardware log of the management controller and contact the vendor support if necessary.
'@

InvokeAsBuiltReportDMTFRedfish = ConvertFrom-StringData @'
    Connecting = Connecting to {0}.
    NoSystem = No server found on {0}. {1}
    SystemFound = Documenting {0}: {1} {2} (vendor: {3}).
    ParagraphTarget = The following sections document the hardware of the server {0}. The data was read from the management controller {1} through the Redfish API.
    UntestedVendor = This report has not been tested with servers of this vendor ({0}). It contains the standard Redfish data, details may be missing.
    ReadError = {0}: resource could not be read: {1}
    Requests = {0}: {1} resources read.
    TargetFailed = The target {0} could not be documented: {1}
'@

GetAbrRfSystem = ConvertFrom-StringData @'
    InfoLevel = System Overview InfoLevel set at {0}.
    Collecting = Collecting information for {0}: System Overview.
    ErrorMessage = Unable to document {0}, section System Overview: {1}
    Heading = System Overview
    Paragraph = The following table summarises the server {0}.
    HostName = Host Name
    Manufacturer = Manufacturer
    Model = Model
    SerialNumber = Serial Number
    Sku = Product ID / SKU
    AssetTag = Asset Tag
    Uuid = UUID
    Processors = Processors
    Memory = Memory
    Bios = BIOS Version
    BootMode = Boot Mode
    SecureBoot = Secure Boot
    Tpm = TPM
    PowerState = Power State
    Health = Health
    HealthFinding = The management controller reports the health of {0} as {1}.
    HealthBP = See the sections of the components and the hardware log for the cause.
    SecureBootFinding = Secure Boot is disabled.
    SecureBootBP = Enable Secure Boot if the operating system supports it.
'@

GetAbrRfManager = ConvertFrom-StringData @'
    InfoLevel = Management Controller InfoLevel set at {0}.
    Collecting = Collecting information for {0}: Management Controller.
    ErrorMessage = Unable to document {0}, section Management Controller: {1}
    Heading = Management Controller
    Paragraph = The following tables document the management controller of {0}.
    Address = Address
    HostName = Host Name
    Model = Model
    Firmware = Firmware Version
    RedfishVersion = Redfish Version
    NtpServers = NTP Servers
    Status = Status
    HeadingInterfaces = Management Network
    Interface = Interface
    MacAddress = MAC Address
    IPv4 = IPv4 Address
    SubnetMask = Subnet Mask
    Gateway = Gateway
    Origin = Origin
    Vlan = VLAN
    Dns = DNS Servers
    HeadingServices = Network Services
    Service = Service
    Enabled = Enabled
    Port = Port
    HeadingLicenses = Licenses
    License = License
    LicenseType = Type
    Expiration = Expiration
    ServiceFinding = Insecure services are enabled on the management controller: {0}.
    ServiceBP = Disable these services if no monitoring or management software needs them.
    LicenseExpired = The license {0} expired on {1}.
    LicenseExpiring = The license {0} expires on {1}.
    LicenseBP = Check whether a permanent license is installed as well.
'@

GetAbrRfProcessor = ConvertFrom-StringData @'
    InfoLevel = Processors InfoLevel set at {0}.
    Collecting = Collecting information for {0}: Processors.
    ErrorMessage = Unable to document {0}, section Processors: {1}
    Heading = Processors
    Paragraph = The following table lists the processors of {0}.
    Socket = Socket
    Type = Type
    Model = Model
    Cores = Cores
    Threads = Threads
    MaxSpeed = Max. MHz
    Status = Status
    HealthFinding = Processors with status {1}: {0}.
'@

GetAbrRfMemory = ConvertFrom-StringData @'
    InfoLevel = Memory InfoLevel set at {0}.
    Collecting = Collecting information for {0}: Memory.
    ErrorMessage = Unable to document {0}, section Memory: {1}
    Heading = Memory
    Paragraph = {0} has {1} memory modules with {2} GiB in total.
    ParagraphSlots = {0} has {1} memory modules in {2} slots with {3} GiB in total.
    Slot = Slot
    Capacity = Capacity
    Type = Type
    Speed = MHz
    Manufacturer = Manufacturer
    PartNumber = Part Number
    SerialNumber = Serial Number
    Status = Status
    HealthFinding = Memory modules with status {1}: {0}.
'@

GetAbrRfStorage = ConvertFrom-StringData @'
    InfoLevel = Storage InfoLevel set at {0}.
    Collecting = Collecting information for {0}: Storage.
    ErrorMessage = Unable to document {0}, section Storage: {1}
    Heading = Storage
    Paragraph = The following tables document the local storage of {0}.
    HeadingControllers = Storage Controllers
    Controller = Controller
    Location = Location
    Firmware = Firmware
    Cache = Cache
    SerialNumber = Serial Number
    DriveCount = Drives
    Status = Status
    HeadingDrives = Physical Drives
    Bay = Bay
    Model = Model
    Capacity = Capacity
    Media = Media
    LifeLeft = Life Left
    HeadingVolumes = Volumes
    Volume = Volume
    Raid = RAID
    Members = Drives
    ControllerFinding = Storage controllers with status {1}: {0}.
    DriveFinding = Drives with status {1}: {0}.
    DriveBP = Replace the drive and check the state of the RAID volume.
    PredictedFinding = The controller predicts a failure of these drives: {0}.
    LifeFinding = Drives with 10 % or less remaining life: {0}.
    LifeBP = Plan the replacement of these drives.
    VolumeFinding = Volumes with status {1}: {0}.
    VolumeBP = Check the drives of the volume and make sure that a current backup exists.
'@

GetAbrRfNetwork = ConvertFrom-StringData @'
    InfoLevel = Network Adapters InfoLevel set at {0}.
    Collecting = Collecting information for {0}: Network Adapters.
    ErrorMessage = Unable to document {0}, section Network Adapters: {1}
    Heading = Network Adapters
    Paragraph = The following tables document the network adapters of {0}.
    HeadingAdapters = Adapters
    Adapter = Adapter
    Location = Location
    Firmware = Firmware
    SerialNumber = Serial Number
    PortCount = Ports
    Status = Status
    HeadingPorts = Ports
    Port = Port
    Addresses = MAC Address / WWN
    Link = Link
    Speed = Speed
    Neighbour = Switch (LLDP)
    NeighbourPort = Switch Port
    HealthFinding = Network adapters with status {1}: {0}.
    HealthBP = Check cabling, transceivers and the switch ports.
'@

GetAbrRfPCIe = ConvertFrom-StringData @'
    InfoLevel = PCIe Devices InfoLevel set at {0}.
    Collecting = Collecting information for {0}: PCIe Devices.
    ErrorMessage = Unable to document {0}, section PCIe Devices: {1}
    Heading = PCIe Devices
    Paragraph = The following table lists the PCIe devices of {0}.
    Device = Device
    Slot = Slot
    Manufacturer = Manufacturer
    Model = Model
    Firmware = Firmware
'@

GetAbrRfPower = ConvertFrom-StringData @'
    InfoLevel = Power InfoLevel set at {0}.
    Collecting = Collecting information for {0}: Power.
    ErrorMessage = Unable to document {0}, section Power: {1}
    Heading = Power
    Paragraph = The following tables document the power supplies and the power consumption of {0}.
    Redundancy = Redundancy Mode
    RedundancyStatus = Redundancy Status
    Consumed = Current Consumption
    Average = Average Consumption
    Maximum = Maximum Consumption
    HeadingSupplies = Power Supplies
    PowerSupply = Name
    Model = Model
    PartNumber = Part Number
    SerialNumber = Serial Number
    Firmware = Firmware
    Capacity = Capacity
    Output = Output
    Status = Status
    HealthFinding = Power supplies with status {1}: {0}.
    HealthBP = Check the power cords and the power supplies.
    RedundancyFinding = The power supplies are not redundant.
    SingleFinding = The server has only one power supply.
    SingleBP = Install a second power supply and connect it to a separate circuit.
'@

GetAbrRfCooling = ConvertFrom-StringData @'
    InfoLevel = Cooling InfoLevel set at {0}.
    Collecting = Collecting information for {0}: Cooling.
    ErrorMessage = Unable to document {0}, section Cooling: {1}
    Heading = Cooling
    Paragraph = The following tables document the fans and temperatures of {0}.
    HeadingFans = Fans
    Fan = Fan
    Speed = Speed
    Status = Status
    HeadingTemperatures = Temperatures
    Sensor = Sensor
    Reading = Reading
    WarningLimit = Warning At
    CriticalLimit = Critical At
    FanFinding = Fans with status {1}: {0}.
    SensorFinding = Temperature sensors with status {1}: {0}.
    SensorBP = Check the air flow, the fans and the room temperature.
'@

GetAbrRfFirmware = ConvertFrom-StringData @'
    InfoLevel = Firmware InfoLevel set at {0}.
    Collecting = Collecting information for {0}: Firmware.
    ErrorMessage = Unable to document {0}, section Firmware: {1}
    Heading = Firmware
    Paragraph = The following table lists the installed firmware versions of {0}.
    Component = Component
    Location = Location
    Version = Version
    ReleaseDate = Release Date
'@

GetAbrRfLog = ConvertFrom-StringData @'
    InfoLevel = Hardware Logs InfoLevel set at {0}.
    Collecting = Collecting information for {0}: Hardware Logs.
    ErrorMessage = Unable to document {0}, section Hardware Logs: {1}
    Heading = Hardware Logs
    Paragraph = The following table summarises the hardware logs of {0}.
    Log = Log
    Entries = Entries
    Critical = Critical
    Warning = Warning
    HeadingEntries = Critical and Warning Events
    ParagraphEntries = The newest {0} critical and warning events of each log (UTC).
    Created = Time
    Severity = Severity
    Message = Message
    Repaired = Repaired
    OpenFinding = Critical events in the hardware logs that are not marked as repaired: {0}, the newest from {1} (UTC).
    OpenBP = Check whether these events are still relevant.
'@

GetAbrRfHealthCheckSummary = ConvertFrom-StringData @'
    Collecting = Collecting information for {0}: Health Check Summary.
    ErrorMessage = Unable to document {0}, section Health Check Summary: {1}
    Heading = Health Check Summary
    NoFindings = The health checks of {0} have no findings.
    Paragraph = The health checks of {0} have {1} findings.
    Area = Area
    Severity = Severity
    Finding = Finding
    Recommendation = Recommendation
'@

}
