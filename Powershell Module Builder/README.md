# PowerShell Module Builder

A simplified PowerShell module builder that follows [Microsoft's PowerShell signing documentation](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_signing?view=powershell-7.5) to copy, sign, and publish modules to a local NuGet repository.

## Features

- **One Function**: Single `Build-Module` function does everything
- **Flexible Input**: Accepts either module directory or PSM1 file path
- **Microsoft Compliant**: Follows official PowerShell signing documentation
- **Strong Key Protection**: Automatically enables strong private key protection for certificates
- **JSON Configuration**: Customizable settings via JSON configuration file
- **Certificate Export**: Includes installable PFX certificate in published package
- **File Type Support**: Signs all PowerShell file types as per Microsoft documentation:
  - `.ps1` script files
  - `.psm1` module files  
  - `.psd1` module manifest and data files
  - `.ps1xml` type and format XML files
  - `.cdxml` CDXML script files
  - `.xaml` XAML script files

## Quick Start

```powershell
# Import the module
Import-Module ".\ModuleBuilder.psm1" -Force

# Build from module directory
Build-Module -Path "C:\MyModule"

# Build from PSM1 file
Build-Module -Path "C:\MyModule\MyModule.psm1"

# Build with custom directory and repository
Build-Module -Path "C:\MyModule" -BuildDirectory "C:\Build" -RepositoryName "MyRepo"

# Build with custom configuration
Build-Module -Path "C:\MyModule" -ConfigPath ".\build-config.json"
```

## Configuration

The module uses a JSON configuration file for settings. Create a `build-config.json` file:

```json
{
    "Certificate": {
        "Subject": "CN=PowerShell Code Signing Cert",
        "Type": "CodeSigning",
        "CertStoreLocation": "Cert:\\CurrentUser\\My",
        "HashAlgorithm": "sha256",
        "KeyUsage": "DigitalSignature",
        "FriendlyName": "PowerShell Code Signing",
        "ValidityPeriod": "Years",
        "ValidityPeriodUnits": 1,
        "ExportPassword": "ModuleBuilder123!",
        "TimestampServer": "http://timestamp.digicert.com"
    },
    "Signing": {
        "FileTypes": [".ps1", ".psm1", ".psd1", ".ps1xml", ".cdxml", ".xaml"],
        "IncludeTimestamp": true,
        "StrongPrivateKeyProtection": true
    },
    "Repository": {
        "SourceLocation": "C:\\Temp\\PowerShellLocalRepo",
        "PublishLocation": "C:\\Temp\\PowerShellLocalRepo",
        "InstallationPolicy": "Trusted"
    }
}
```

## Function Reference

### Build-Module

Builds a PowerShell module by copying, signing, and publishing to a local repository.

**Parameters:**
- `Path` (Mandatory): Path to the module directory or PSM1 file to build
- `BuildDirectory` (Optional): Directory where the module will be built (defaults to temp directory)
- `RepositoryName` (Optional): Name of the local repository (defaults to "LocalPowerShellRepo")
- `ConfigPath` (Optional): Path to JSON configuration file for build settings

**Returns:**
- Success status
- Build directory path
- Repository name
- Number of files signed
- Certificate thumbprint
- Error information (if any)

## How It Works

1. **Create Build Directory**: Creates a temporary build directory
2. **Copy Module**: Copies the entire module directory to build location
3. **Setup Repository**: Creates and registers a local PowerShell repository
4. **Sign Files**: Signs all PowerShell files according to Microsoft documentation
5. **Export Certificate**: Exports PFX certificate for inclusion in package
6. **Publish Module**: Publishes the signed module to the local repository

## Strong Private Key Protection

The ModuleBuilder automatically enables strong private key protection for all certificates it creates, following [Microsoft's security recommendations](https://learn.microsoft.com/en-us/powershell/module/microsoft.powershell.core/about/about_signing?view=powershell-7.5). This prevents malicious programs from using your certificate to sign scripts without your knowledge.

**How it works:**
1. Creates a self-signed certificate using `New-SelfSignedCertificate`
2. Exports the certificate to a temporary PFX file
3. Re-imports the certificate with strong protection enabled (`-Exportable:$false`)
4. Creates a separate exportable certificate for the published package

This ensures that:
- The signing certificate has strong private key protection
- The private key cannot be exported or used by other applications
- A separate exportable certificate is included in the published package for installation

## Certificate Installation

The module exports a PFX certificate file that can be installed on other PCs:

```powershell
# Install the PFX certificate on another PC
Import-PfxCertificate -FilePath "CodeSigningCertificate.pfx" -CertStoreLocation Cert:\LocalMachine\TrustedPublisher -Password (ConvertTo-SecureString -String "ModuleBuilder123!" -AsPlainText -Force)

# Or install to Current User store
Import-PfxCertificate -FilePath "CodeSigningCertificate.pfx" -CertStoreLocation Cert:\CurrentUser\TrustedPublisher -Password (ConvertTo-SecureString -String "ModuleBuilder123!" -AsPlainText -Force)
```

## Requirements

- PowerShell 7.0 or later
- Internet connection (for timestamp server during signing)
- Windows (for code signing functionality)

## Examples

See `Example-Usage.ps1` for comprehensive usage examples.

## Testing

Run `Test-BuildModule.ps1` to test the module with the included ExampleModule.

## Notes

- This module follows Microsoft's official PowerShell signing documentation
- No execution policies are modified by this module
- All operations work on copies of your module, never touching the original
- The published package includes the PFX certificate for easy installation
