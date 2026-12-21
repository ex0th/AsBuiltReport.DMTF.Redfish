# Checks the language files of the module:
# - every function that reads strings has a section in the en-US file
# - every string a function reads with $LocalizedData.<Key> exists in that section
# - every other language has the same sections and keys as en-US
#
# A missing string shows as an empty heading, label or message, which is easy to miss when testing in one language.

BeforeDiscovery {
    $ModuleFolder = Join-Path $PSScriptRoot '..\AsBuiltReport.DMTF.Redfish'
    $script:FunctionFiles = @(Get-ChildItem -Path (Join-Path $ModuleFolder 'Src') -Filter '*.ps1' -Recurse |
            ForEach-Object { @{ Name = $_.BaseName; Path = $_.FullName } })
    $script:LanguageFolders = @(Get-ChildItem -Path (Join-Path $ModuleFolder 'Language') -Directory |
            Where-Object { $_.Name -ne 'en-US' } |
            ForEach-Object { @{ Name = $_.Name } })
}

BeforeAll {
    $script:LanguageFolder = Join-Path $PSScriptRoot '..\AsBuiltReport.DMTF.Redfish\Language'
    $script:LanguageFile = 'DMTFRedfish.psd1'
    $script:Template = Import-LocalizedData -BaseDirectory $script:LanguageFolder -UICulture 'en-US' -FileName $script:LanguageFile
}

Describe 'Localization Data' {

    It 'has an en-US language file' {
        Join-Path $script:LanguageFolder "en-US\$script:LanguageFile" | Should -Exist
        $script:Template | Should -Not -BeNullOrEmpty
    }

    It '<Name> reads only strings that exist in en-US' -ForEach $script:FunctionFiles {
        $Text = Get-Content -Path $Path -Raw
        $SectionMatch = [regex]::Match($Text, '\$LocalizedData\s*=\s*\$reportTranslate\.(?<section>\w+)')
        if ($Name -like 'Get-Abr*' -or $Name -like 'Invoke-AsBuiltReport*') {
            $SectionMatch.Success | Should -BeTrue -Because "$Name should load its strings with `$LocalizedData = `$reportTranslate.<Section>"
        }
        if ($SectionMatch.Success) {
            $SectionName = $SectionMatch.Groups['section'].Value
            $SectionName | Should -Be ($Name -replace '[-.]', '') -Because 'each function reads the section named after it'
            $Section = $script:Template[$SectionName]
            $Section | Should -Not -BeNullOrEmpty -Because "section '$SectionName' must exist in en-US"

            # Static keys only. Keys built at runtime, such as $LocalizedData["Status$Value"], are not checked here.
            $Keys = @([regex]::Matches($Text, '\$LocalizedData\.(?<key>\w+)') | ForEach-Object { $_.Groups['key'].Value }) +
                @([regex]::Matches($Text, '\$LocalizedData\[''(?<key>\w+)''\]') | ForEach-Object { $_.Groups['key'].Value }) |
                Sort-Object -Unique
            foreach ($Key in $Keys) {
                $Section.ContainsKey($Key) | Should -BeTrue -Because "'$Key' is used in $Name"
            }
        }
    }

    It '<Name> has the same sections and keys as en-US' -ForEach $script:LanguageFolders {
        $Translation = Import-LocalizedData -BaseDirectory $script:LanguageFolder -UICulture $Name -FileName $script:LanguageFile
        @($Translation.Keys | Sort-Object) | Should -Be @($script:Template.Keys | Sort-Object)
        foreach ($SectionName in $script:Template.Keys) {
            @($Translation[$SectionName].Keys | Sort-Object) | Should -Be @($script:Template[$SectionName].Keys | Sort-Object) -Because "section '$SectionName' must match en-US"
        }
    }

}

