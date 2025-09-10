@{
    RootModule = 'ModuleBuilder.psm1'
    ModuleVersion = '1.0.0'
    CompatiblePSEditions = @('Desktop', 'Core')
    GUID = 'a1b2c3d4-e5f6-7890-abcd-ef1234567890'
    Author = 'ModuleBuilder'
    CompanyName = 'ModuleBuilder'
    Copyright = '(c) ModuleBuilder. All rights reserved.'
    Description = 'A simple PowerShell module builder that copies, signs, and publishes modules according to Microsoft documentation.'
    PowerShellVersion = '7.0'
    FunctionsToExport = @('Build-Module')
    CmdletsToExport = @()
    VariablesToExport = @()
    AliasesToExport = @()
    PrivateData = @{
        PSData = @{
            Tags = @('Module', 'Builder', 'Publishing', 'NuGet', 'CodeSigning')
            ReleaseNotes = 'Simplified module builder following Microsoft PowerShell signing documentation.'
        }
    }
}
