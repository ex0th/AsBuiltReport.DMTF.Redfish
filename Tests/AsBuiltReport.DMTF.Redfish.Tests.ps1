BeforeAll {
    # Import the module under test
    # Requires AsBuiltReport.Core to be installed
    Import-Module AsBuiltReport.Core -ErrorAction Stop
    Import-Module (Join-Path $PSScriptRoot '..\AsBuiltReport.DMTF.Redfish\AsBuiltReport.DMTF.Redfish.psd1') -Force -ErrorAction Stop

    $script:ModuleFolder = Join-Path $PSScriptRoot '..\AsBuiltReport.DMTF.Redfish'
    $script:SourceText = (Get-ChildItem -Path (Join-Path $script:ModuleFolder 'Src') -Filter '*.ps1' -Recurse |
            ForEach-Object { Get-Content -Path $_.FullName -Raw }) -join "`n"
}

Describe 'AsBuiltReport.DMTF.Redfish' {

    Context 'Module Manifest' {

        BeforeAll {
            $script:manifest = Test-ModuleManifest -Path (Join-Path $PSScriptRoot '..\AsBuiltReport.DMTF.Redfish\AsBuiltReport.DMTF.Redfish.psd1') -ErrorAction Stop
        }

        It 'has a valid manifest' {
            $script:manifest | Should -Not -BeNullOrEmpty
        }

        It 'has the correct module name' {
            $script:manifest.Name | Should -Be 'AsBuiltReport.DMTF.Redfish'
        }

        It 'requires AsBuiltReport.Core' {
            $script:manifest.RequiredModules.Name | Should -Contain 'AsBuiltReport.Core'
        }

    }

    Context 'Public Functions' {

        It 'exports Invoke-AsBuiltReport.DMTF.Redfish' {
            $commands = @(Get-Command -Module 'AsBuiltReport.DMTF.Redfish')
            $commands.Name | Should -Contain 'Invoke-AsBuiltReport.DMTF.Redfish'
        }

        It 'does not export private functions' {
            $commands = @(Get-Command -Module 'AsBuiltReport.DMTF.Redfish')
            $commands.Name | Should -Be @('Invoke-AsBuiltReport.DMTF.Redfish')
        }

    }

    Context 'Module Structure' {

        It 'has a <_> folder' -ForEach @('Src\Public', 'Src\Private', 'Language\en-US') {
            Join-Path $script:ModuleFolder $_ | Should -Exist
        }

        It 'has a Samples folder' {
            Join-Path $PSScriptRoot '..\Samples' | Should -Exist
        }

        It 'gives every private report section function the Get-Abr prefix' {
            # Helper functions live in the other subfolders of Src\Private and use the prefix Rf.
            $Files = @(Get-ChildItem -Path (Join-Path $script:ModuleFolder 'Src\Private\Report') -Filter '*.ps1')
            $Files.Count | Should -BeGreaterThan 0
            foreach ($File in $Files) {
                $File.BaseName | Should -Match '^Get-Abr\w+$'
            }
        }

    }

    Context 'Report Configuration' {

        BeforeAll {
            $script:Config = Get-Content -Path (Join-Path $script:ModuleFolder 'AsBuiltReport.DMTF.Redfish.json') -Raw | ConvertFrom-Json
        }

        It 'has the standard Report settings' {
            foreach ($Setting in 'Name', 'Version', 'Status', 'Language', 'ShowCoverPageImage', 'ShowTableOfContents', 'ShowHeaderFooter', 'ShowTableCaptions') {
                $script:Config.Report.PSObject.Properties.Name | Should -Contain $Setting
            }
        }

        It 'uses InfoLevel values between 0 and 5' {
            foreach ($Setting in $script:Config.InfoLevel.PSObject.Properties | Where-Object { $_.Name -ne '_comment_' }) {
                $Setting.Value | Should -BeOfType [ValueType] -Because "InfoLevel.$($Setting.Name) is a number"
                $Setting.Value | Should -BeIn (0..5) -Because "InfoLevel.$($Setting.Name) must be 0 to 5"
            }
        }

        It 'uses true or false for every HealthCheck setting' {
            foreach ($Section in $script:Config.HealthCheck.PSObject.Properties | Where-Object { $_.Name -ne '_comment_' }) {
                foreach ($Setting in $Section.Value.PSObject.Properties | Where-Object { $_.Name -ne '_comment_' }) {
                    $Setting.Value | Should -BeOfType [bool] -Because "HealthCheck.$($Section.Name).$($Setting.Name) is a switch"
                }
            }
        }

        It 'only has InfoLevel settings that the code reads' {
            foreach ($Setting in $script:Config.InfoLevel.PSObject.Properties.Name | Where-Object { $_ -ne '_comment_' }) {
                $script:SourceText | Should -Match ('\$InfoLevel\.' + [regex]::Escape($Setting) + '\b') -Because "InfoLevel.$Setting is in the JSON"
            }
        }

        It 'only has HealthCheck settings that the code reads' {
            foreach ($Section in $script:Config.HealthCheck.PSObject.Properties | Where-Object { $_.Name -ne '_comment_' }) {
                foreach ($Setting in $Section.Value.PSObject.Properties.Name | Where-Object { $_ -ne '_comment_' }) {
                    $Pattern = '\$Healthcheck\.' + [regex]::Escape($Section.Name) + '\.' + [regex]::Escape($Setting) + '\b'
                    $script:SourceText | Should -Match "(?i)$Pattern" -Because "HealthCheck.$($Section.Name).$Setting is in the JSON"
                }
            }
        }

    }

    Context 'Code Quality' {

        It 'passes PSScriptAnalyzer with no errors or warnings' {
            $Settings = Join-Path $PSScriptRoot '..\.github\workflows\PSScriptAnalyzerSettings.psd1'
            $Results = @(Invoke-ScriptAnalyzer -Path $script:ModuleFolder -Recurse -Settings $Settings -Severity Error, Warning)
            $Results | ForEach-Object { "$($_.ScriptName):$($_.Line) $($_.RuleName): $($_.Message)" } | Should -BeNullOrEmpty
        }

    }

}

