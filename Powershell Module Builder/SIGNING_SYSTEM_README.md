# PowerShell Module Code Signing System

A comprehensive code signing system integrated with the PowerShell Module Builder that provides secure signing, unsigning, and integrity verification for PowerShell modules.

## Features

- **Certificate Management**: Create, add, and remove code signing certificates
- **File Signing**: Sign individual PowerShell files or entire modules
- **File Unsigning**: Remove signatures and restore original file state
- **Integrity Verification**: Track file integrity with checksum headers
- **Backup System**: Automatic backup and restore with cleanup
- **Module Integration**: Seamless integration with the module publishing workflow
- **Error Handling**: Comprehensive error handling with automatic restoration

## Quick Start

### 1. Create a Code Signing Certificate

```powershell
# Create a self-signed certificate
$cert = New-CodeSigningCertificate -SubjectName "My Code Signing Certificate" -ValidityPeriod 365

# Or create and export to a file
$cert = New-CodeSigningCertificate -SubjectName "My Code Signing Certificate" -ValidityPeriod 365 -ExportPath "C:\Certs\MyCert.pfx"
```

### 2. Sign Module Files

```powershell
# Sign all files in a module
Sign-ModuleFiles -ModulePath "C:\MyModule" -Thumbprint $cert.Thumbprint

# Or sign a single file
Sign-PowerShellFile -FilePath "C:\Scripts\MyScript.ps1" -Thumbprint $cert.Thumbprint
```

### 3. Publish Module with Signing

```powershell
# Publish with signing (signs before publishing, unsigns after)
Publish-ModuleWithSigning -ModulePath "C:\MyModule" -Author "John Doe" -Description "My Module" -SignFiles -Thumbprint $cert.Thumbprint -UnsignAfterPublish

# Or publish and keep files signed
Publish-ModuleWithSigning -ModulePath "C:\MyModule" -Author "John Doe" -Description "My Module" -SignFiles -Thumbprint $cert.Thumbprint
```

## Certificate Management

### New-CodeSigningCertificate

Creates a self-signed code signing certificate.

**Parameters:**
- `SubjectName`: The subject name for the certificate
- `ValidityPeriod`: Validity period in days (default: 365)
- `KeyLength`: RSA key length in bits (default: 2048)
- `StoreLocation`: Certificate store location (default: CurrentUser)
- `StoreName`: Certificate store name (default: My)
- `ExportPath`: Optional path to export the certificate as .pfx

**Example:**
```powershell
$cert = New-CodeSigningCertificate -SubjectName "PowerShell Code Signing" -ValidityPeriod 730 -ExportPath "C:\Certs\CodeSigning.pfx"
```

### Add-CertificateToStore

Adds a certificate to the Windows certificate store.

**Parameters:**
- `CertificatePath`: Path to the certificate file (.pfx or .cer)
- `Certificate`: A certificate object to add
- `Password`: Password for .pfx files
- `StoreLocation`: Certificate store location
- `StoreName`: Certificate store name

**Example:**
```powershell
Add-CertificateToStore -CertificatePath "C:\Certs\MyCert.pfx" -Password $securePassword
```

### Remove-CertificateFromStore

Removes a certificate from the Windows certificate store.

**Parameters:**
- `Thumbprint`: The thumbprint of the certificate to remove
- `SubjectName`: The subject name of the certificate to remove
- `StoreLocation`: Certificate store location
- `StoreName`: Certificate store name

**Example:**
```powershell
Remove-CertificateFromStore -Thumbprint "1234567890ABCDEF1234567890ABCDEF12345678"
```

## File Signing

### Sign-PowerShellFile

Signs a single PowerShell file with a code signing certificate.

**Parameters:**
- `FilePath`: Path to the PowerShell file to sign
- `Certificate`: The code signing certificate to use
- `Thumbprint`: The thumbprint of the certificate to use
- `SubjectName`: The subject name of the certificate to use
- `BackupPath`: Optional path to store backup files
- `AddChecksumHeader`: Add checksum header for integrity tracking
- `Force`: Force signing even if file is already signed

**Example:**
```powershell
Sign-PowerShellFile -FilePath "C:\Scripts\MyScript.ps1" -Thumbprint $cert.Thumbprint -BackupPath "C:\Backups"
```

### Sign-ModuleFiles

Signs all PowerShell files in a module directory.

**Parameters:**
- `ModulePath`: Path to the module directory to sign
- `Certificate`: The code signing certificate to use
- `Thumbprint`: The thumbprint of the certificate to use
- `SubjectName`: The subject name of the certificate to use
- `BackupPath`: Optional path to store backup files
- `AddChecksumHeaders`: Add checksum headers to track original file state
- `Recurse`: Sign files in subdirectories recursively
- `Force`: Force signing even if files are already signed
- `CleanupBackups`: Clean up backup files after successful signing

**Example:**
```powershell
Sign-ModuleFiles -ModulePath "C:\MyModule" -Thumbprint $cert.Thumbprint -CleanupBackups
```

## File Unsigning

### Unsign-PowerShellFile

Removes digital signatures from a PowerShell file and restores original content.

**Parameters:**
- `FilePath`: Path to the PowerShell file to unsign
- `BackupPath`: Optional path to store backup files
- `RemoveChecksumHeader`: Remove checksum headers that were added during signing
- `VerifyChecksum`: Verify that original checksums match before unsigning
- `Force`: Force unsigning even if checksum verification fails

**Example:**
```powershell
Unsign-PowerShellFile -FilePath "C:\Scripts\MyScript.ps1" -VerifyChecksum
```

### Unsign-ModuleFiles

Removes digital signatures from all PowerShell files in a module directory.

**Parameters:**
- `ModulePath`: Path to the module directory to unsign
- `BackupPath`: Optional path to store backup files
- `RemoveChecksumHeaders`: Remove checksum headers that were added during signing
- `VerifyChecksums`: Verify that original checksums match before unsigning
- `Recurse`: Unsign files in subdirectories recursively
- `Force`: Force unsigning even if checksum verification fails
- `CleanupBackups`: Clean up backup files after successful unsigning

**Example:**
```powershell
Unsign-ModuleFiles -ModulePath "C:\MyModule" -CleanupBackups
```

## Integrity Verification

### Get-FileChecksum

Calculates a file's checksum for integrity verification.

**Parameters:**
- `FilePath`: Path to the file to calculate checksum for
- `Algorithm`: The hash algorithm to use (default: SHA256)

**Example:**
```powershell
$checksum = Get-FileChecksum -FilePath "C:\Scripts\MyScript.ps1" -Algorithm SHA256
```

### Test-FileIntegrity

Tests file integrity using checksum headers.

**Parameters:**
- `FilePath`: Path to the file to test
- `Algorithm`: The hash algorithm to use for verification

**Example:**
```powershell
$result = Test-FileIntegrity -FilePath "C:\Scripts\MyScript.ps1"
if ($result.IntegrityValid) {
    Write-Host "File integrity verified" -ForegroundColor Green
}
```

## Backup Management

### New-SigningBackup

Creates a backup of a file before signing operations.

**Parameters:**
- `FilePath`: Path to the file to backup
- `BackupDirectory`: Directory to store the backup
- `Prefix`: Prefix for the backup filename
- `IncludeTimestamp`: Include timestamp in the backup filename

**Example:**
```powershell
$backupPath = New-SigningBackup -FilePath "C:\Scripts\MyScript.ps1" -BackupDirectory "C:\Backups"
```

### Restore-SigningBackup

Restores a file from a signing backup.

**Parameters:**
- `FilePath`: Path to the file to restore
- `BackupPath`: Path to the backup file to restore from
- `Force`: Force restoration even if target file is newer

**Example:**
```powershell
Restore-SigningBackup -FilePath "C:\Scripts\MyScript.ps1" -BackupPath "C:\Backups\MyScript_backup_20231201_120000.ps1"
```

### Clear-SigningBackups

Cleans up old signing backup files.

**Parameters:**
- `BackupDirectory`: Directory containing backup files
- `OlderThanDays`: Remove backup files older than this many days
- `WhatIf`: Show what would be deleted without actually deleting

**Example:**
```powershell
Clear-SigningBackups -BackupDirectory "C:\Backups" -OlderThanDays 7
```

## Module Publishing Integration

### Publish-ModuleWithSigning

Publishes a PowerShell module with integrated code signing.

**Parameters:**
- `ModulePath`: The path to the module directory to publish
- `ModuleName`: The name of the module
- `Author`: The author of the module
- `Description`: Description of the module
- `Version`: Version of the module
- `SignFiles`: Sign the module files before publishing
- `UnsignAfterPublish`: Unsign the module files after publishing
- `Certificate`: The code signing certificate to use
- `Thumbprint`: The thumbprint of the certificate to use
- `SubjectName`: The subject name of the certificate to use
- `CleanupBackups`: Clean up backup files after successful operations

**Example:**
```powershell
Publish-ModuleWithSigning -ModulePath "C:\MyModule" -Author "John Doe" -Description "My Module" -SignFiles -Thumbprint $cert.Thumbprint -UnsignAfterPublish -CleanupBackups
```

## Testing

### Test-SigningSystem

Tests the code signing system functionality.

**Parameters:**
- `TestDirectory`: Directory to use for test files
- `CleanupAfterTest`: Clean up test files and certificates after testing
- `Verbose`: Show detailed test output

**Example:**
```powershell
$testResult = Test-SigningSystem -Verbose
if ($testResult.Success) {
    Write-Host "All tests passed!" -ForegroundColor Green
}
```

## Complete Workflow Example

```powershell
# 1. Create a certificate
$cert = New-CodeSigningCertificate -SubjectName "My Code Signing Certificate" -ValidityPeriod 365

# 2. Test the signing system
Test-SigningSystem -Verbose

# 3. Sign a module
Sign-ModuleFiles -ModulePath "C:\MyModule" -Thumbprint $cert.Thumbprint

# 4. Publish with signing (signs before, unsigns after)
Publish-ModuleWithSigning -ModulePath "C:\MyModule" -Author "John Doe" -Description "My Module" -SignFiles -Thumbprint $cert.Thumbprint -UnsignAfterPublish -CleanupBackups

# 5. Clean up certificate
Remove-CertificateFromStore -Thumbprint $cert.Thumbprint
```

## Security Considerations

1. **Certificate Storage**: Store certificates securely and use strong passwords for .pfx files
2. **Backup Management**: Regularly clean up backup files to prevent disk space issues
3. **Integrity Verification**: Always verify file integrity before and after operations
4. **Error Handling**: The system automatically restores files from backups if operations fail
5. **Access Control**: Ensure only authorized users can access signing certificates

## Troubleshooting

### Common Issues

1. **Certificate Not Found**: Ensure the certificate is in the correct store and accessible
2. **Signing Fails**: Check that the certificate has code signing capabilities
3. **Integrity Verification Fails**: The file may have been modified since signing
4. **Backup Restoration Fails**: Check that backup files exist and are accessible

### Debug Mode

Use `-Verbose` for detailed output:
```powershell
Sign-ModuleFiles -ModulePath "C:\MyModule" -Thumbprint $cert.Thumbprint -Verbose
```

### Test the System

Always test the signing system before using in production:
```powershell
$testResult = Test-SigningSystem -Verbose
```

## Requirements

- PowerShell 7.0 or later
- Windows certificate store access
- Administrative privileges for LocalMachine certificate operations
- Sufficient disk space for backup files

## License

This code signing system is part of the PowerShell Module Builder project and is provided as-is for educational and development purposes.
