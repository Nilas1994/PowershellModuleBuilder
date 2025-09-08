# PowerShell Module Code Signing - Quick Start Guide

This guide shows you how to quickly get started with the integrated code signing system in the PowerShell Module Builder.

## What You Get

✅ **Complete Code Signing System** - Sign and unsign PowerShell files and modules  
✅ **Certificate Management** - Create, add, and remove code signing certificates  
✅ **Integrity Verification** - Track file integrity with checksum headers  
✅ **Automatic Backups** - Backup and restore files with automatic cleanup  
✅ **Module Integration** - Seamlessly integrated with the module publishing workflow  
✅ **Error Handling** - Comprehensive error handling with automatic restoration  

## Quick Start (5 Minutes)

### 1. Create a Code Signing Certificate

```powershell
# Create a self-signed certificate for testing
$cert = New-CodeSigningCertificate -SubjectName "My Code Signing Certificate" -ValidityPeriod 365

# The certificate is automatically added to your certificate store
Write-Host "Certificate created with thumbprint: $($cert.Thumbprint)"
```

### 2. Test the Signing System

```powershell
# Run comprehensive tests to ensure everything works
$testResult = Test-SigningSystem -Verbose

if ($testResult.Success) {
    Write-Host "✓ All tests passed! The signing system is ready to use." -ForegroundColor Green
} else {
    Write-Host "✗ Some tests failed. Please check the errors above." -ForegroundColor Red
}
```

### 3. Sign Your Module Files

```powershell
# Sign all PowerShell files in your module
Sign-ModuleFiles -ModulePath "C:\MyModule" -Thumbprint $cert.Thumbprint

# Or sign a single file
Sign-PowerShellFile -FilePath "C:\Scripts\MyScript.ps1" -Thumbprint $cert.Thumbprint
```

### 4. Publish Module with Signing

```powershell
# Publish your module with integrated signing
Publish-ModuleWithSigning -ModulePath "C:\MyModule" -Author "Your Name" -Description "My Awesome Module" -SignFiles -Thumbprint $cert.Thumbprint -UnsignAfterPublish -CleanupBackups
```

### 5. Clean Up

```powershell
# Remove the certificate when done
Remove-CertificateFromStore -Thumbprint $cert.Thumbprint -Force
```

## Complete Example

Here's a complete example that demonstrates the entire workflow:

```powershell
# Import the module
Import-Module ".\ModuleBuilder.psm1" -Force

# 1. Create a certificate
Write-Host "Creating code signing certificate..." -ForegroundColor Yellow
$cert = New-CodeSigningCertificate -SubjectName "Example Code Signing Certificate" -ValidityPeriod 365

# 2. Test the system
Write-Host "Testing signing system..." -ForegroundColor Yellow
$testResult = Test-SigningSystem
if (-not $testResult.Success) {
    Write-Error "Signing system tests failed"
    exit 1
}

# 3. Create a test module
Write-Host "Creating test module..." -ForegroundColor Yellow
$modulePath = ".\TestModule"
New-Item -Path $modulePath -ItemType Directory -Force | Out-Null
New-Item -Path "$modulePath\Public" -ItemType Directory -Force | Out-Null

# Create a test function
$testFunction = @"
function Get-Greeting {
    param([string]`$Name = "World")
    return "Hello, `$Name! This is a signed PowerShell module."
}
"@
Set-Content -Path "$modulePath\Public\Get-Greeting.ps1" -Value $testFunction -Encoding UTF8

# Create the main module file
$moduleContent = @"
# TestModule.psm1
Get-ChildItem -Path "`$PSScriptRoot\Public" -Filter "*.ps1" -Recurse | ForEach-Object { . `$_.FullName }
Export-ModuleMember -Function *
"@
Set-Content -Path "$modulePath\TestModule.psm1" -Value $moduleContent -Encoding UTF8

# 4. Sign the module
Write-Host "Signing module files..." -ForegroundColor Yellow
$signResult = Sign-ModuleFiles -ModulePath $modulePath -Thumbprint $cert.Thumbprint
if ($signResult.Success) {
    Write-Host "✓ Module signed successfully" -ForegroundColor Green
}

# 5. Publish with signing
Write-Host "Publishing module with signing..." -ForegroundColor Yellow
$publishResult = Publish-ModuleWithSigning -ModulePath $modulePath -Author "Example Author" -Description "Example signed module" -SignFiles -Thumbprint $cert.Thumbprint -UnsignAfterPublish -CleanupBackups

if ($publishResult.Success) {
    Write-Host "✓ Module published with signing successfully" -ForegroundColor Green
} else {
    Write-Host "✗ Publishing failed: $($publishResult.Errors -join ', ')" -ForegroundColor Red
}

# 6. Test the published module
Write-Host "Testing published module..." -ForegroundColor Yellow
try {
    Install-Module -Name "TestModule" -Repository "LocalRepo" -Force -Scope CurrentUser
    Import-Module TestModule -Force
    $greeting = Get-Greeting -Name "Code Signing"
    Write-Host "✓ Module test successful: $greeting" -ForegroundColor Green
    Uninstall-Module -Name "TestModule" -Force -ErrorAction SilentlyContinue
} catch {
    Write-Host "✗ Module test failed: $($_.Exception.Message)" -ForegroundColor Red
}

# 7. Clean up
Write-Host "Cleaning up..." -ForegroundColor Yellow
Remove-Item $modulePath -Recurse -Force -ErrorAction SilentlyContinue
Remove-CertificateFromStore -Thumbprint $cert.Thumbprint -Force -ErrorAction SilentlyContinue

Write-Host "✓ Complete example finished!" -ForegroundColor Green
```

## Key Features Explained

### 🔐 **Certificate Management**
- Create self-signed certificates for testing
- Add existing certificates from files
- Remove certificates when no longer needed
- Automatic certificate store management

### ✍️ **File Signing**
- Sign individual PowerShell files (.ps1, .psm1, .psd1)
- Sign entire module directories recursively
- Add checksum headers for integrity tracking
- Automatic backup creation before signing

### 🔄 **File Unsigning**
- Remove digital signatures and restore original content
- Remove checksum headers
- Verify file integrity before unsigning
- Automatic backup and restore on failure

### 🛡️ **Integrity Verification**
- Track original file state with checksum headers
- Verify file integrity before and after operations
- Detect unauthorized modifications
- Support for multiple hash algorithms (MD5, SHA1, SHA256, SHA384, SHA512)

### 💾 **Backup System**
- Automatic backup creation before operations
- Restore from backup if operations fail
- Clean up old backup files automatically
- Configurable backup locations

### 🔧 **Module Integration**
- Seamlessly integrated with module publishing
- Sign before publishing, unsign after (optional)
- Maintain original file state
- Comprehensive error handling

## Advanced Usage

### Custom Backup Location
```powershell
Sign-ModuleFiles -ModulePath "C:\MyModule" -Thumbprint $cert.Thumbprint -BackupPath "C:\MyBackups"
```

### Force Operations
```powershell
# Force signing even if already signed
Sign-ModuleFiles -ModulePath "C:\MyModule" -Thumbprint $cert.Thumbprint -Force

# Force unsigning even if checksum verification fails
Unsign-ModuleFiles -ModulePath "C:\MyModule" -Force
```

### Clean Up Backups
```powershell
# Clean up backup files older than 7 days
Clear-SigningBackups -BackupDirectory "C:\Backups" -OlderThanDays 7

# Clean up all backup files
Clear-SigningBackups -BackupDirectory "C:\Backups"
```

### Verify File Integrity
```powershell
# Test file integrity
$result = Test-FileIntegrity -FilePath "C:\Scripts\MyScript.ps1"
if ($result.IntegrityValid) {
    Write-Host "File integrity verified" -ForegroundColor Green
} else {
    Write-Host "File integrity check failed" -ForegroundColor Red
}
```

## Troubleshooting

### Common Issues

1. **"Certificate not found"**
   - Ensure the certificate is in the correct store
   - Check the thumbprint is correct
   - Verify the certificate hasn't expired

2. **"Signing failed"**
   - Check the certificate has code signing capabilities
   - Ensure the file isn't already signed (use -Force to override)
   - Verify the file is a supported type (.ps1, .psm1, .psd1)

3. **"Integrity verification failed"**
   - The file may have been modified since signing
   - Use -Force to override the check
   - Check if the file has the correct checksum header

4. **"Backup restoration failed"**
   - Check that backup files exist
   - Verify backup file permissions
   - Ensure sufficient disk space

### Debug Mode

Use `-Verbose` for detailed output:
```powershell
Sign-ModuleFiles -ModulePath "C:\MyModule" -Thumbprint $cert.Thumbprint -Verbose
```

### Test the System

Always test before using in production:
```powershell
$testResult = Test-SigningSystem -Verbose
```

## Security Best Practices

1. **Store certificates securely** - Use strong passwords for .pfx files
2. **Regular cleanup** - Clean up backup files regularly
3. **Verify integrity** - Always verify file integrity before operations
4. **Test thoroughly** - Test the system before using in production
5. **Monitor access** - Ensure only authorized users can access signing certificates

## Next Steps

1. **Read the full documentation** - See `SIGNING_SYSTEM_README.md` for complete details
2. **Run the example** - Execute `Example-SigningWorkflow.ps1` to see the complete workflow
3. **Test your setup** - Run `Test-SigningSystem` to verify everything works
4. **Start signing** - Begin signing your PowerShell modules with confidence!

---

**Need help?** Check the comprehensive documentation in `SIGNING_SYSTEM_README.md` or run the example workflow in `Example-SigningWorkflow.ps1`.
