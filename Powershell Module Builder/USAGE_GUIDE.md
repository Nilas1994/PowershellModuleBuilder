# PowerShell Module Builder - Usage Guide

## Overview

The PowerShell Module Builder is a comprehensive solution for creating, signing, and publishing PowerShell modules to local repositories. It provides integrated code signing capabilities and streamlines the entire module development workflow.

## Quick Start

### 1. Basic Module Creation

```powershell
# Import the module
Import-Module ".\ModuleBuilder.psm1" -Force

# Create a new module structure
$result = Initialize-ModuleStructure -ModuleName "MyModule" -ModulePath ".\MyModule" -Author "Your Name" -Description "My awesome module"

# Add your functions to the Public and Private folders
# Then publish the module
$publishResult = Publish-ModuleComplete -ModulePath ".\MyModule" -Author "Your Name" -Description "My awesome module"
```

### 2. Module with Code Signing

```powershell
# Test the signing system first
Test-SigningSystem

# Create a certificate
$cert = New-CodeSigningCertificate -SubjectName "My Code Signing Certificate" -ValidityPeriod 365 -ExportPath ".\MyCert.pfx"

# Sign your module files
$signResult = Sign-ModuleFiles -ModulePath ".\MyModule" -Thumbprint $cert.Thumbprint -BackupPath ".\Backups"

# Publish with signing
$publishResult = Publish-ModuleWithSigning -ModulePath ".\MyModule" -Author "Your Name" -Description "My signed module" -SignFiles -Thumbprint $cert.Thumbprint
```

## Available Functions

### Module Management
- `Initialize-ModuleStructure` - Creates a complete module structure with folders and manifest
- `Get-ModuleFiles` - Discovers all PowerShell files in a module
- `New-ModuleManifestFile` - Creates or updates a module manifest file
- `Publish-ModuleComplete` - Publishes a module to a local repository
- `Publish-ModuleWithSigning` - Publishes a module with integrated code signing

### Code Signing
- `Test-SigningSystem` - Tests the code signing system configuration
- `New-CodeSigningCertificate` - Creates a new code signing certificate
- `Sign-ModuleFiles` - Signs all PowerShell files in a module
- `Unsign-ModuleFiles` - Removes signatures from module files
- `Sign-PowerShellFile` - Signs a single PowerShell file
- `Unsign-PowerShellFile` - Removes signature from a single file

### File Operations
- `Get-FileChecksum` - Calculates file checksums
- `Test-FileIntegrity` - Verifies file integrity
- `Add-ChecksumHeader` - Adds checksum headers to files
- `Remove-ChecksumHeader` - Removes checksum headers

### Backup and Restore
- `New-SigningBackup` - Creates backup of files before signing
- `Restore-SigningBackup` - Restores files from backup
- `Clear-SigningBackups` - Cleans up backup files

### Certificate Management
- `Add-CertificateToStore` - Adds certificate to local store
- `Remove-CertificateFromStore` - Removes certificate from local store

## Example Scripts

### 1. Example-SigningWorkflow.ps1
A complete example demonstrating the code signing workflow:
- Tests the signing system
- Creates a certificate
- Builds a test module
- Signs the module files
- Publishes with signing
- Tests the published module
- Cleans up

**Usage:**
```powershell
.\Example-SigningWorkflow.ps1
.\Example-SigningWorkflow.ps1 -TestModuleName "MyTest" -SkipCleanup
```

### 2. Complete-Example.ps1
A comprehensive example showing all module capabilities:
- Module structure creation
- File operations and integrity testing
- Code signing (optional)
- Module publishing (optional)
- Complete testing and cleanup

**Usage:**
```powershell
.\Complete-Example.ps1
.\Complete-Example.ps1 -ModuleName "MyModule" -SkipSigning -SkipPublishing
```

## Module Structure

The module builder creates the following structure:
```
MyModule/
├── MyModule.psd1          # Module manifest
├── MyModule.psm1          # Main module file
├── Public/                # Public functions (exported)
│   └── *.ps1
├── Private/               # Private functions (not exported)
│   └── *.ps1
├── Data/                  # Module data files
│   └── ModuleData.json
├── Docs/                  # Documentation
│   └── README.md
└── Tests/                 # Pester tests
    └── MyModule.Tests.ps1
```

## Code Signing Workflow

1. **Test System**: Run `Test-SigningSystem` to verify configuration
2. **Create Certificate**: Use `New-CodeSigningCertificate` to create a signing certificate
3. **Sign Files**: Use `Sign-ModuleFiles` to sign all PowerShell files
4. **Publish**: Use `Publish-ModuleWithSigning` to publish with signing
5. **Cleanup**: Use `Unsign-ModuleFiles` to remove signatures if needed

## Error Handling

All functions return objects with:
- `Success` (boolean) - Whether the operation succeeded
- `Error` or `Errors` - Error messages if the operation failed
- Additional properties specific to the operation

Example:
```powershell
$result = Sign-ModuleFiles -ModulePath ".\MyModule" -Thumbprint $cert.Thumbprint
if ($result.Success) {
    Write-Host "Signed $($result.FilesSigned) files"
} else {
    Write-Host "Error: $($result.Errors -join ', ')"
}
```

## Requirements

- PowerShell 7.0 or later
- Windows (for code signing functionality)
- Appropriate permissions for certificate operations
- NuGet package provider (for module publishing)

## Troubleshooting

### Common Issues

1. **Signing System Test Fails**
   - Ensure you're running as Administrator
   - Check that the certificate store is accessible
   - Verify PowerShell execution policy allows script execution

2. **Module Publishing Fails**
   - Ensure NuGet package provider is installed
   - Check that the target repository exists
   - Verify module manifest is valid

3. **Certificate Issues**
   - Ensure you have permission to create certificates
   - Check that the certificate store is not corrupted
   - Verify the certificate file path is accessible

### Getting Help

Use `Get-Help` with any function for detailed information:
```powershell
Get-Help Initialize-ModuleStructure -Full
Get-Help Sign-ModuleFiles -Examples
```

## Best Practices

1. **Always test first**: Use `Test-SigningSystem` before attempting to sign files
2. **Use backups**: The signing functions automatically create backups
3. **Clean up**: Remove test certificates and files when done
4. **Validate**: Test your module after publishing
5. **Document**: Use proper help documentation in your functions

## License

This module is provided as-is for educational and development purposes. Please ensure you have appropriate permissions for any code signing operations in your environment.
