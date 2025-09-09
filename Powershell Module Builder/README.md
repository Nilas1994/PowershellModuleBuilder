# PowerShell Module Builder

A comprehensive PowerShell module development and publishing solution that automates the creation, code signing, and publishing of PowerShell modules to local NuGet repositories.

## Features

- **Complete Module Structure Creation**: Automatically creates standard module directories and files
- **Integrated Code Signing**: Full code signing workflow with certificate management
- **Intelligent Manifest Generation**: Automatically creates module manifests with proper metadata
- **Local Repository Publishing**: Publishes modules to local NuGet repositories with optional signing
- **File Integrity Testing**: Built-in file verification and checksum validation
- **Backup and Restore**: Automatic backup before signing with restore capabilities
- **PowerShell 7+ Compatible**: Designed specifically for modern PowerShell versions
- **Comprehensive Examples**: Complete workflow examples and documentation

## Quick Start

### 1. Basic Module Creation and Publishing

```powershell
# Import the module
Import-Module ".\ModuleBuilder.psm1" -Force

# Create a new module structure
Initialize-ModuleStructure -ModuleName "MyModule" -ModulePath "." -Author "Your Name" -Description "My awesome module"

# Publish the module
Publish-ModuleComplete -ModulePath ".\MyModule" -Author "Your Name" -Description "My module"
```

### 2. Complete Workflow with Code Signing

```powershell
# Import the module
Import-Module ".\ModuleBuilder.psm1" -Force

# Run the complete example
.\Example-SigningWorkflow.ps1 -TestModuleName "MySignedModule"
```

### 3. PSM1-Based Module Creation

```powershell
# Create a signed module package from an existing PSM1 file
New-ModuleFromPSM1 -PSM1Path "C:\MyModule\MyModule.psm1" -Author "Your Name" -Description "My Module" -SignFiles
```

### 4. Comprehensive Example

```powershell
# Run the comprehensive example showing all capabilities
.\Complete-Example.ps1 -ModuleName "MyCompleteModule" -SkipCleanup
```

## Usage Examples

### Basic Module Creation and Publishing

```powershell
# Create module structure
$result = Initialize-ModuleStructure -ModuleName "MyModule" -Author "John Doe" -Description "My awesome module"

# Add your functions to Public/ and Private/ folders
# Then publish
Publish-ModuleComplete -ModulePath ".\MyModule" -Author "John Doe" -Description "My module"
```

### Code Signing Workflow

```powershell
# Test the signing system
Test-SigningSystem

# Create a certificate
$cert = New-CodeSigningCertificate -SubjectName "My Code Signing Certificate" -ValidityPeriod 365 -ExportPath ".\MyCert.pfx"

# Sign module files
Sign-ModuleFiles -ModulePath ".\MyModule" -Thumbprint $cert.Thumbprint -BackupPath ".\Backups"

# Publish with signing
Publish-ModuleWithSigning -ModulePath ".\MyModule" -Author "John Doe" -Description "My signed module" -SignFiles -Thumbprint $cert.Thumbprint
```

### File Operations

```powershell
# Get all module files
$files = Get-ModuleFiles -ModulePath ".\MyModule"

# Test file integrity
Test-FileIntegrity -FilePath ".\MyModule\Public\Get-Something.ps1"

# Calculate file checksum
$checksum = Get-FileChecksum -FilePath ".\MyModule\Public\Get-Something.ps1"
```

## Module Structure

The ModuleBuilder creates the following standard module structure:

```
MyModule/
├── MyModule.psm1          # Main module file (auto-generated)
├── MyModule.psd1          # Module manifest (auto-generated)
├── Public/                # Public functions (exported)
│   └── *.ps1
├── Private/               # Private functions (not exported)
│   └── *.ps1
├── Data/                  # Module data files
│   └── ModuleData.json
├── Docs/                  # Documentation
│   └── README.md
├── Tests/                 # Pester tests
│   └── MyModule.Tests.ps1
├── .gitignore             # Git ignore file
└── README.md              # Module documentation
```

## Available Functions

### Module Management
- `Initialize-ModuleStructure` - Creates a complete module structure with folders and manifest
- `New-ModuleFromPSM1` - Creates a signed module package from an existing PSM1 file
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

For detailed help on any function, use:
```powershell
Get-Help Initialize-ModuleStructure -Full
```

## What It Does

1. **Creates Module Structure**: Automatically creates standard module directories and files
2. **Scans Module Files**: Discovers Public and Private function directories and files
3. **Creates Module Manifest**: Generates a proper .psd1 file with metadata and function exports
4. **Code Signing**: Optional certificate creation, file signing, and verification
5. **Sets Up Local Repository**: Creates and registers a local NuGet repository if needed
6. **Publishes Module**: Uses official PowerShell `Publish-Module` cmdlet with optional signing
7. **Verifies Publication**: Confirms the module was published successfully
8. **Cleanup**: Optional cleanup of temporary files and certificates

## Requirements

- PowerShell 7.0 or later
- PowerShellGet module (included with PowerShell 7+)
- NuGet provider (automatically installed)
- Windows (for code signing functionality)
- Appropriate permissions for certificate operations

## Installation

1. Download the entire ModuleBuilder directory
2. Import the module: `Import-Module ".\ModuleBuilder.psm1" -Force`
3. Run the examples to get started:
   - `.\Example-SigningWorkflow.ps1` - Basic workflow with signing
   - `.\Complete-Example.ps1` - Comprehensive demonstration

## Troubleshooting

### Common Issues

1. **PowerShell Version**: Make sure you're using PowerShell 7+ with `pwsh` command
2. **Signing System**: Run `Test-SigningSystem` to verify code signing setup
3. **Module Structure**: Use `Initialize-ModuleStructure` to create proper structure
4. **Certificate Issues**: Ensure you have permission to create certificates
5. **Repository Issues**: The functions automatically create local repositories

### Debug Mode

Use `-Verbose` for detailed output:
```powershell
Initialize-ModuleStructure -ModuleName "MyModule" -Verbose
Publish-ModuleComplete -ModulePath ".\MyModule" -Verbose
```

### Getting Help

For detailed help on any function:
```powershell
Get-Help Initialize-ModuleStructure -Full
Get-Help Sign-ModuleFiles -Examples
```

## Example Workflow

```powershell
# 1. Import the module
Import-Module ".\ModuleBuilder.psm1" -Force

# 2. Create a module structure
Initialize-ModuleStructure -ModuleName "MyAwesomeModule" -Author "Your Name" -Description "My awesome module"

# 3. Add functions to Public\ and Private\ folders
# (Add your function code to the appropriate folders)

# 4. Test the signing system (optional)
Test-SigningSystem

# 5. Create and use a certificate (optional)
$cert = New-CodeSigningCertificate -SubjectName "My Code Signing Certificate" -ValidityPeriod 365 -ExportPath ".\MyCert.pfx"

# 6. Sign the module files (optional)
Sign-ModuleFiles -ModulePath ".\MyAwesomeModule" -Thumbprint $cert.Thumbprint -BackupPath ".\Backups"

# 7. Publish the module
Publish-ModuleWithSigning -ModulePath ".\MyAwesomeModule" -Author "Your Name" -Description "My awesome module" -SignFiles -Thumbprint $cert.Thumbprint

# 8. Install and use the module
Install-Module -Name "MyAwesomeModule" -Repository "LocalRepo" -Force
Import-Module MyAwesomeModule
Get-Greeting -Name "World"
```

## Examples

The module includes several example scripts to help you get started:

- **Example-SigningWorkflow.ps1** - Complete workflow example with code signing
- **Example-PSM1Workflow.ps1** - PSM1-based module creation workflow
- **Complete-Example.ps1** - Comprehensive example showing all capabilities
- **PSM1-Usage-Example.ps1** - Simple usage examples for PSM1 workflow
- **ExampleModule/** - Example module structure showing proper organization

Run the examples to see the module in action:
```powershell
# Basic signing workflow
.\Example-SigningWorkflow.ps1

# PSM1-based workflow (creates from existing PSM1 files)
.\Example-PSM1Workflow.ps1

# Comprehensive example (keeps files for inspection)
.\Complete-Example.ps1 -SkipCleanup
```

## Documentation

- **USAGE_GUIDE.md** - Comprehensive usage guide with all functions
- **SIGNING_QUICK_START.md** - Quick start guide for code signing
- **SIGNING_SYSTEM_README.md** - Detailed code signing system documentation

## License

This project is provided as-is for educational and development purposes.

## Contributing

Feel free to modify and improve the functions to suit your needs!
