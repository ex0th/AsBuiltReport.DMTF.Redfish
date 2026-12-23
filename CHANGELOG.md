# :arrows_clockwise: DMTF Redfish As Built Report Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Added

- Repository files of the AsBuiltReport Plaster template: issue and pull request templates, contributing guide, code of conduct, security policy, VS Code settings, sample reports
- Template tests for manifest, exported functions, module structure, report configuration and language files; tests also run on Linux
- Progress messages and localised error messages in every report section
- README banner in the style of the AsBuiltReport modules
- Section on the configuration of the management controller: network settings, user accounts, directory services, SNMP, SMTP, alert destinations, TLS and HTTPS certificate, with health checks for default SNMP communities, missing alert destinations, outdated TLS versions and expiring certificates

### Changed

- README and module manifest follow the structure of the Plaster template
- One workflow per task (Pester, PSScriptAnalyzer, Release, Stale) instead of the combined CI workflow

### Fixed

- Fibre Channel ports of iDRAC show the world wide port name instead of the node name
- The finding on open critical log events names the date of the newest event

## [0.1.0-prototype1] - 2026-12-21

### Added

- Redfish layer with session login, `$expand`, paging and vendor detection
- Chapters: system, management controller, processors, memory, storage, network adapters with LLDP neighbours, PCIe devices, power, cooling, firmware, hardware logs, health check summary
- HPE OEM data for Smart Array controllers, network adapters and licenses of iLO 5
- English and German report language
- Redfish mockup folders as report target
- Pester tests with trimmed captures of HPE iLO 5, Dell iDRAC9 and Lenovo XCC
