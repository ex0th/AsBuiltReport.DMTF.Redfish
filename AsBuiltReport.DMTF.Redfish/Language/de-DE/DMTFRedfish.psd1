# culture = 'de-DE'
@{

RfCommon = ConvertFrom-StringData @'
    Culture = de-DE
    Yes = Ja
    No = Nein
    StateOK = OK
    StateWarning = Warnung
    StateCritical = Kritisch
    StateEnabled = Aktiviert
    StateDisabled = Deaktiviert
    StateAbsent = Nicht vorhanden
    StateOn = Ein
    StateOff = Aus
    StateUp = Verbunden
    StateDown = Getrennt
    StateStatic = Statisch
    StatePerpetual = Unbefristet
    StateProduction = Produktiv
    StateTrial = Test
    HealthCheck = Zustandsprüfung:
    HardwareBP = Hardware-Log des Management-Controllers prüfen und bei Bedarf den Support des Herstellers kontaktieren.
'@

InvokeAsBuiltReportDMTFRedfish = ConvertFrom-StringData @'
    Connecting = Verbindung zu {0} wird hergestellt.
    NoSystem = Auf {0} wurde kein Server gefunden. {1}
    SystemFound = {0} wird dokumentiert: {1} {2} (Hersteller: {3}).
    ParagraphTarget = Die folgenden Abschnitte dokumentieren die Hardware des Servers {0}. Die Daten stammen vom Management-Controller {1} und wurden über die Redfish-API gelesen.
    UntestedVendor = Dieser Report wurde mit Servern dieses Herstellers ({0}) nicht getestet. Er enthält die Standarddaten von Redfish, Einzelheiten können fehlen.
    ReadError = {0}: Ressource konnte nicht gelesen werden: {1}
    Requests = {0}: {1} Ressourcen gelesen.
    TargetFailed = Das Ziel {0} konnte nicht dokumentiert werden: {1}
'@

GetAbrRfSystem = ConvertFrom-StringData @'
    InfoLevel = Systemübersicht: InfoLevel ist auf {0} gesetzt.
    Collecting = Informationen zu {0} werden gesammelt: Systemübersicht.
    ErrorMessage = {0}, Abschnitt Systemübersicht konnte nicht dokumentiert werden: {1}
    Heading = Systemübersicht
    Paragraph = Die folgende Tabelle fasst den Server {0} zusammen.
    HostName = Hostname
    Manufacturer = Hersteller
    Model = Modell
    SerialNumber = Seriennummer
    Sku = Produktnummer / SKU
    AssetTag = Asset-Tag
    Uuid = UUID
    Processors = Prozessoren
    Memory = Arbeitsspeicher
    Bios = BIOS-Version
    BootMode = Startmodus
    SecureBoot = Secure Boot
    Tpm = TPM
    PowerState = Betriebszustand
    Health = Zustand
    HealthFinding = Der Management-Controller meldet für {0} den Zustand {1}.
    HealthBP = Die Ursache steht in den Abschnitten der Komponenten und im Hardware-Log.
    SecureBootFinding = Secure Boot ist deaktiviert.
    SecureBootBP = Secure Boot aktivieren, wenn das Betriebssystem es unterstützt.
'@

GetAbrRfManager = ConvertFrom-StringData @'
    InfoLevel = Management-Controller: InfoLevel ist auf {0} gesetzt.
    Collecting = Informationen zu {0} werden gesammelt: Management-Controller.
    ErrorMessage = {0}, Abschnitt Management-Controller konnte nicht dokumentiert werden: {1}
    Heading = Management-Controller
    Paragraph = Die folgenden Tabellen dokumentieren den Management-Controller von {0}.
    Address = Adresse
    HostName = Hostname
    Model = Modell
    Firmware = Firmware-Version
    RedfishVersion = Redfish-Version
    NtpServers = NTP-Server
    Status = Status
    HeadingInterfaces = Management-Netzwerk
    Interface = Schnittstelle
    MacAddress = MAC-Adresse
    IPv4 = IPv4-Adresse
    SubnetMask = Subnetzmaske
    Gateway = Gateway
    Origin = Herkunft
    Vlan = VLAN
    Dns = DNS-Server
    HeadingServices = Netzwerkdienste
    Service = Dienst
    Enabled = Aktiviert
    Port = Port
    HeadingLicenses = Lizenzen
    License = Lizenz
    LicenseType = Typ
    Expiration = Ablauf
    ServiceFinding = Auf dem Management-Controller sind unsichere Dienste aktiviert: {0}.
    ServiceBP = Diese Dienste deaktivieren, wenn keine Überwachungs- oder Verwaltungssoftware sie benötigt.
    LicenseExpired = Die Lizenz {0} ist am {1} abgelaufen.
    LicenseExpiring = Die Lizenz {0} läuft am {1} ab.
    LicenseBP = Prüfen, ob zusätzlich eine unbefristete Lizenz installiert ist.
'@

GetAbrRfProcessor = ConvertFrom-StringData @'
    InfoLevel = Prozessoren: InfoLevel ist auf {0} gesetzt.
    Collecting = Informationen zu {0} werden gesammelt: Prozessoren.
    ErrorMessage = {0}, Abschnitt Prozessoren konnte nicht dokumentiert werden: {1}
    Heading = Prozessoren
    Paragraph = Die folgende Tabelle listet die Prozessoren von {0} auf.
    Socket = Sockel
    Type = Typ
    Model = Modell
    Cores = Kerne
    Threads = Threads
    MaxSpeed = Max. MHz
    Status = Status
    HealthFinding = Prozessoren mit Status {1}: {0}.
'@

GetAbrRfMemory = ConvertFrom-StringData @'
    InfoLevel = Arbeitsspeicher: InfoLevel ist auf {0} gesetzt.
    Collecting = Informationen zu {0} werden gesammelt: Arbeitsspeicher.
    ErrorMessage = {0}, Abschnitt Arbeitsspeicher konnte nicht dokumentiert werden: {1}
    Heading = Arbeitsspeicher
    Paragraph = {0} hat {1} Speichermodule mit insgesamt {2} GiB.
    ParagraphSlots = {0} hat {1} Speichermodule in {2} Steckplätzen mit insgesamt {3} GiB.
    Slot = Steckplatz
    Capacity = Kapazität
    Type = Typ
    Speed = MHz
    Manufacturer = Hersteller
    PartNumber = Teilenummer
    SerialNumber = Seriennummer
    Status = Status
    HealthFinding = Speichermodule mit Status {1}: {0}.
'@

GetAbrRfStorage = ConvertFrom-StringData @'
    InfoLevel = Speicher: InfoLevel ist auf {0} gesetzt.
    Collecting = Informationen zu {0} werden gesammelt: Speicher.
    ErrorMessage = {0}, Abschnitt Speicher konnte nicht dokumentiert werden: {1}
    Heading = Speicher
    Paragraph = Die folgenden Tabellen dokumentieren den lokalen Speicher von {0}.
    HeadingControllers = Speichercontroller
    Controller = Controller
    Location = Position
    Firmware = Firmware
    Cache = Cache
    SerialNumber = Seriennummer
    DriveCount = Disks
    Status = Status
    HeadingDrives = Physische Laufwerke
    Bay = Schacht
    Model = Modell
    Capacity = Kapazität
    Media = Medium
    LifeLeft = Rest
    HeadingVolumes = Volumes
    Volume = Volume
    Raid = RAID
    Members = Laufwerke
    ControllerFinding = Speichercontroller mit Status {1}: {0}.
    DriveFinding = Laufwerke mit Status {1}: {0}.
    DriveBP = Laufwerk ersetzen und den Zustand des RAID-Volumes prüfen.
    PredictedFinding = Der Controller sagt einen Ausfall dieser Laufwerke voraus: {0}.
    LifeFinding = Laufwerke mit höchstens 10 % Restlebensdauer: {0}.
    LifeBP = Austausch dieser Laufwerke einplanen.
    VolumeFinding = Volumes mit Status {1}: {0}.
    VolumeBP = Laufwerke des Volumes prüfen und sicherstellen, dass eine aktuelle Sicherung vorhanden ist.
'@

GetAbrRfNetwork = ConvertFrom-StringData @'
    InfoLevel = Netzwerkadapter: InfoLevel ist auf {0} gesetzt.
    Collecting = Informationen zu {0} werden gesammelt: Netzwerkadapter.
    ErrorMessage = {0}, Abschnitt Netzwerkadapter konnte nicht dokumentiert werden: {1}
    Heading = Netzwerkadapter
    Paragraph = Die folgenden Tabellen dokumentieren die Netzwerkadapter von {0}.
    HeadingAdapters = Adapter
    Adapter = Adapter
    Location = Position
    Firmware = Firmware
    SerialNumber = Seriennummer
    PortCount = Ports
    Status = Status
    HeadingPorts = Ports
    Port = Port
    Addresses = MAC-Adresse / WWN
    Link = Link
    Speed = Link-Rate
    Neighbour = Switch (LLDP)
    NeighbourPort = Switch-Port
    HealthFinding = Netzwerkadapter mit Status {1}: {0}.
    HealthBP = Verkabelung, Transceiver und Switch-Ports prüfen.
'@

GetAbrRfPCIe = ConvertFrom-StringData @'
    InfoLevel = PCIe-Geräte: InfoLevel ist auf {0} gesetzt.
    Collecting = Informationen zu {0} werden gesammelt: PCIe-Geräte.
    ErrorMessage = {0}, Abschnitt PCIe-Geräte konnte nicht dokumentiert werden: {1}
    Heading = PCIe-Geräte
    Paragraph = Die folgende Tabelle listet die PCIe-Geräte von {0} auf.
    Device = Gerät
    Slot = Steckplatz
    Manufacturer = Hersteller
    Model = Modell
    Firmware = Firmware
'@

GetAbrRfPower = ConvertFrom-StringData @'
    InfoLevel = Stromversorgung: InfoLevel ist auf {0} gesetzt.
    Collecting = Informationen zu {0} werden gesammelt: Stromversorgung.
    ErrorMessage = {0}, Abschnitt Stromversorgung konnte nicht dokumentiert werden: {1}
    Heading = Stromversorgung
    Paragraph = Die folgenden Tabellen dokumentieren die Netzteile und den Stromverbrauch von {0}.
    Redundancy = Redundanzmodus
    RedundancyStatus = Redundanzstatus
    Consumed = Aktueller Verbrauch
    Average = Durchschnittlicher Verbrauch
    Maximum = Maximaler Verbrauch
    HeadingSupplies = Netzteile
    PowerSupply = Name
    Model = Modell
    PartNumber = Teilenummer
    SerialNumber = Seriennummer
    Firmware = Firmware
    Capacity = Leistung
    Output = Abgabe
    Status = Status
    HealthFinding = Netzteile mit Status {1}: {0}.
    HealthBP = Netzkabel und Netzteile prüfen.
    RedundancyFinding = Die Netzteile sind nicht redundant.
    SingleFinding = Der Server hat nur ein Netzteil.
    SingleBP = Zweites Netzteil einbauen und an einen getrennten Stromkreis anschließen.
'@

GetAbrRfCooling = ConvertFrom-StringData @'
    InfoLevel = Kühlung: InfoLevel ist auf {0} gesetzt.
    Collecting = Informationen zu {0} werden gesammelt: Kühlung.
    ErrorMessage = {0}, Abschnitt Kühlung konnte nicht dokumentiert werden: {1}
    Heading = Kühlung
    Paragraph = Die folgenden Tabellen dokumentieren die Lüfter und Temperaturen von {0}.
    HeadingFans = Lüfter
    Fan = Lüfter
    Speed = Drehzahl
    Status = Status
    HeadingTemperatures = Temperaturen
    Sensor = Sensor
    Reading = Messwert
    WarningLimit = Warnung ab
    CriticalLimit = Kritisch ab
    FanFinding = Lüfter mit Status {1}: {0}.
    SensorFinding = Temperatursensoren mit Status {1}: {0}.
    SensorBP = Luftstrom, Lüfter und Raumtemperatur prüfen.
'@

GetAbrRfFirmware = ConvertFrom-StringData @'
    InfoLevel = Firmware: InfoLevel ist auf {0} gesetzt.
    Collecting = Informationen zu {0} werden gesammelt: Firmware.
    ErrorMessage = {0}, Abschnitt Firmware konnte nicht dokumentiert werden: {1}
    Heading = Firmware
    Paragraph = Die folgende Tabelle listet die installierten Firmware-Versionen von {0} auf.
    Component = Komponente
    Location = Position
    Version = Version
    ReleaseDate = Datum
'@

GetAbrRfLog = ConvertFrom-StringData @'
    InfoLevel = Hardware-Logs: InfoLevel ist auf {0} gesetzt.
    Collecting = Informationen zu {0} werden gesammelt: Hardware-Logs.
    ErrorMessage = {0}, Abschnitt Hardware-Logs konnte nicht dokumentiert werden: {1}
    Heading = Hardware-Logs
    Paragraph = Die folgende Tabelle fasst die Hardware-Logs von {0} zusammen.
    Log = Log
    Entries = Einträge
    Critical = Kritisch
    Warning = Warnung
    HeadingEntries = Kritische Ereignisse und Warnungen
    ParagraphEntries = Die neuesten {0} kritischen Ereignisse und Warnungen je Log (UTC).
    Created = Zeit
    Severity = Schweregrad
    Message = Meldung
    Repaired = Behoben
    OpenFinding = Kritische Ereignisse in den Hardware-Logs, die nicht als behoben markiert sind: {0}, das neueste von {1} (UTC).
    OpenBP = Prüfen, ob diese Ereignisse noch relevant sind.
'@

GetAbrRfHealthCheckSummary = ConvertFrom-StringData @'
    Collecting = Informationen zu {0} werden gesammelt: Zusammenfassung der Zustandsprüfung.
    ErrorMessage = {0}, Abschnitt Zusammenfassung der Zustandsprüfung konnte nicht dokumentiert werden: {1}
    Heading = Zusammenfassung der Zustandsprüfung
    NoFindings = Die Zustandsprüfungen von {0} haben keine Befunde ergeben.
    Paragraph = Die Zustandsprüfungen von {0} haben {1} Befunde ergeben.
    Area = Bereich
    Severity = Schweregrad
    Finding = Befund
    Recommendation = Empfehlung
'@

}
