# ModuleBuilder.psd1
# PowerShell Module Builder Manifest

@{
    RootModule = 'ModuleBuilder.psm1'
    ModuleVersion = '1.0.0'
    CompatiblePSEditions = @('Desktop', 'Core')
    GUID = 'a1b2c3d4-e5f6-7890-abcd-ef1234567890'
    Author = 'Module Builder'
    CompanyName = 'Unknown'
    Copyright = '(c) Module Builder. All rights reserved.'
    Description = 'PowerShell Module Builder - Complete publishing solution for local repositories'
    PowerShellVersion = '7.0'
    FunctionsToExport = @(
        'Publish-ModuleComplete',
        'Publish-ModuleWithSigning',
        'Get-ModuleFiles',
        'New-ModuleManifestFile',
        'Initialize-ModuleStructure',
        'New-ModuleFromPSM1',
        'Sign-ModuleFiles',
        'Unsign-ModuleFiles',
        'Test-SigningSystem'
    )
    CmdletsToExport = @()
    VariablesToExport = @()
    AliasesToExport = @()
    PrivateData = @{
        PSData = @{
            Tags = @('Module', 'Builder', 'Publishing', 'NuGet', 'LocalRepo')
            ReleaseNotes = 'Complete PowerShell module publishing solution'
        }
    }
}