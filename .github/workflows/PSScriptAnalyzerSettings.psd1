@{
    ExcludeRules = @(
        'PSUseToExportFieldsInManifest',
        'PSReviewUnusedParameter',
        'PSUseDeclaredVarsMoreThanAssignments',
        'PSAvoidGlobalVars'
    )
    Rules = @{
        # Only allow syntax that every PowerShell edition this module supports understands.
        PSUseCompatibleSyntax = @{
            Enable = $true
            TargetVersions = @('5.1', '7.0')
        }
    }
}

