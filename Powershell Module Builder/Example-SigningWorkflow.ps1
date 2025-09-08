# Example-SigningWorkflow.ps1
# Example script demonstrating the code signing system

#Requires -Version 7.0

<#
.SYNOPSIS
    Example script demonstrating the PowerShell module code signing system.

.DESCRIPTION
    This script demonstrates how to use the code signing system with the PowerShell module builder.
    It shows certificate creation, file signing, module publishing, and cleanup.

.EXAMPLE
    .\Example-SigningWorkflow.ps1
    
    Runs the complete signing workflow example.

.NOTES
    This script requires the ModuleBuilder module to be loaded.
#>

# Import the module
Import-Module ".\ModuleBuilder.psm1" -Force

Write-Host "PowerShell Module Code Signing System Example" -ForegroundColor Green
Write-Host "=" * 50 -ForegroundColor Green

try {
    # Step 1: Test the signing system
    Write-Host "`nStep 1: Testing the signing system..." -ForegroundColor Yellow
    $testResult = Test-SigningSystem -Verbose
    
    if (-not $testResult.Success) {
        Write-Host "Signing system tests failed. Please check the errors above." -ForegroundColor Red
        exit 1
    }
    
    Write-Host "✓ Signing system tests passed!" -ForegroundColor Green

    # Step 2: Create a test certificate
    Write-Host "`nStep 2: Creating a test certificate..." -ForegroundColor Yellow
    $cert = New-CodeSigningCertificate -SubjectName "Example Code Signing Certificate" -ValidityPeriod 365 -ExportPath ".\ExampleCert.pfx"
    
    if ($cert) {
        Write-Host "✓ Certificate created successfully" -ForegroundColor Green
        Write-Host "  Thumbprint: $($cert.Thumbprint)" -ForegroundColor Cyan
        Write-Host "  Subject: $($cert.Subject)" -ForegroundColor Cyan
    } else {
        Write-Host "✗ Failed to create certificate" -ForegroundColor Red
        exit 1
    }

    # Step 3: Create a test module
    Write-Host "`nStep 3: Creating a test module..." -ForegroundColor Yellow
    $testModulePath = ".\TestModule"
    
    # Remove existing test module if it exists
    if (Test-Path $testModulePath) {
        Remove-Item $testModulePath -Recurse -Force
    }
    
    # Create module structure
    New-Item -Path $testModulePath -ItemType Directory -Force | Out-Null
    New-Item -Path "$testModulePath\Public" -ItemType Directory -Force | Out-Null
    New-Item -Path "$testModulePath\Private" -ItemType Directory -Force | Out-Null
    
    # Create a test function
    $testFunction = @"
# Get-Greeting.ps1
function Get-Greeting {
    param(
        [string]`$Name = "World"
    )
    
    return "Hello, `$Name! This is a signed PowerShell module."
}
"@
    
    Set-Content -Path "$testModulePath\Public\Get-Greeting.ps1" -Value $testFunction -Encoding UTF8
    
    # Create the main module file
    $moduleContent = @"
# TestModule.psm1
#Requires -Version 7.0

# Import all function files
Get-ChildItem -Path "`$PSScriptRoot\Public" -Filter "*.ps1" -Recurse -ErrorAction SilentlyContinue | ForEach-Object {
    . `$_.FullName
}

# Export all functions
Export-ModuleMember -Function *
"@
    
    Set-Content -Path "$testModulePath\TestModule.psm1" -Value $moduleContent -Encoding UTF8
    
    Write-Host "✓ Test module created successfully" -ForegroundColor Green

    # Step 4: Sign the module files
    Write-Host "`nStep 4: Signing the module files..." -ForegroundColor Yellow
    $signResult = Sign-ModuleFiles -ModulePath $testModulePath -Thumbprint $cert.Thumbprint -BackupPath ".\SigningBackups"
    
    if ($signResult.Success) {
        Write-Host "✓ Module files signed successfully" -ForegroundColor Green
        Write-Host "  Files signed: $($signResult.FilesSigned)" -ForegroundColor Cyan
        Write-Host "  Files skipped: $($signResult.FilesSkipped)" -ForegroundColor Cyan
    } else {
        Write-Host "✗ Failed to sign module files" -ForegroundColor Red
        Write-Host "  Errors: $($signResult.Errors -join ', ')" -ForegroundColor Red
    }

    # Step 5: Publish the module with signing
    Write-Host "`nStep 5: Publishing the module with signing..." -ForegroundColor Yellow
    $publishResult = Publish-ModuleWithSigning -ModulePath $testModulePath -Author "Example Author" -Description "Example signed module" -SignFiles -Thumbprint $cert.Thumbprint -UnsignAfterPublish -CleanupBackups
    
    if ($publishResult.Success) {
        Write-Host "✓ Module published with signing successfully" -ForegroundColor Green
        Write-Host "  Repository: $($publishResult.PublishingResult.RepositoryName)" -ForegroundColor Cyan
        Write-Host "  Files signed: $($publishResult.SigningResult.FilesSigned)" -ForegroundColor Cyan
        Write-Host "  Files unsigned: $($publishResult.UnsigningResult.FilesUnsigned)" -ForegroundColor Cyan
    } else {
        Write-Host "✗ Failed to publish module with signing" -ForegroundColor Red
        Write-Host "  Errors: $($publishResult.Errors -join ', ')" -ForegroundColor Red
    }

    # Step 6: Test the published module
    Write-Host "`nStep 6: Testing the published module..." -ForegroundColor Yellow
    try {
        Install-Module -Name "TestModule" -Repository "LocalRepo" -Force -Scope CurrentUser
        Import-Module TestModule -Force
        
        $greeting = Get-Greeting -Name "Code Signing"
        Write-Host "✓ Module test successful: $greeting" -ForegroundColor Green
        
        # Uninstall the test module
        Uninstall-Module -Name "TestModule" -Force -ErrorAction SilentlyContinue
    }
    catch {
        Write-Host "✗ Module test failed: $($_.Exception.Message)" -ForegroundColor Red
    }

    # Step 7: Demonstrate unsigning
    Write-Host "`nStep 7: Demonstrating file unsigning..." -ForegroundColor Yellow
    $unsignResult = Unsign-ModuleFiles -ModulePath $testModulePath -BackupPath ".\SigningBackups"
    
    if ($unsignResult.Success) {
        Write-Host "✓ Module files unsigned successfully" -ForegroundColor Green
        Write-Host "  Files unsigned: $($unsignResult.FilesUnsigned)" -ForegroundColor Cyan
        Write-Host "  Files skipped: $($unsignResult.FilesSkipped)" -ForegroundColor Cyan
    } else {
        Write-Host "✗ Failed to unsign module files" -ForegroundColor Red
        Write-Host "  Errors: $($unsignResult.Errors -join ', ')" -ForegroundColor Red
    }

    # Step 8: Clean up
    Write-Host "`nStep 8: Cleaning up..." -ForegroundColor Yellow
    
    # Remove test module
    if (Test-Path $testModulePath) {
        Remove-Item $testModulePath -Recurse -Force
        Write-Host "✓ Test module cleaned up" -ForegroundColor Green
    }
    
    # Remove certificate
    try {
        Remove-CertificateFromStore -Thumbprint $cert.Thumbprint -Force
        Write-Host "✓ Certificate removed from store" -ForegroundColor Green
    }
    catch {
        Write-Host "⚠ Failed to remove certificate from store: $($_.Exception.Message)" -ForegroundColor Yellow
    }
    
    # Remove certificate file
    if (Test-Path ".\ExampleCert.pfx") {
        Remove-Item ".\ExampleCert.pfx" -Force
        Write-Host "✓ Certificate file cleaned up" -ForegroundColor Green
    }
    
    # Clean up backup files
    if (Test-Path ".\SigningBackups") {
        Clear-SigningBackups -BackupDirectory ".\SigningBackups"
        Remove-Item ".\SigningBackups" -Recurse -Force -ErrorAction SilentlyContinue
        Write-Host "✓ Backup files cleaned up" -ForegroundColor Green
    }

    Write-Host "`n" + "=" * 50 -ForegroundColor Green
    Write-Host "✓ Code signing workflow example completed successfully!" -ForegroundColor Green
    Write-Host "=" * 50 -ForegroundColor Green

}
catch {
    Write-Host "`n✗ Example workflow failed: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "Stack trace: $($_.ScriptStackTrace)" -ForegroundColor Red
    exit 1
}
