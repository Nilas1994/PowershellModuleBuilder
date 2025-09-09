# Example-SigningWorkflow.ps1
# Example script demonstrating the complete PowerShell Module Builder with code signing

#Requires -Version 7.0

<#
.SYNOPSIS
    Example script demonstrating the complete PowerShell Module Builder with code signing system.

.DESCRIPTION
    This script demonstrates how to use the complete PowerShell Module Builder with integrated code signing.
    It shows:
    - Module structure creation
    - Certificate creation and management
    - File signing and verification
    - Module publishing with signing
    - Complete cleanup

.EXAMPLE
    .\Example-SigningWorkflow.ps1
    
    Runs the complete module building and signing workflow example.

.PARAMETER SkipCleanup
    Skip the cleanup phase to keep test files for inspection.

.PARAMETER TestModuleName
    Name for the test module to create (default: "TestModule").

.NOTES
    This script requires the ModuleBuilder module to be loaded.
    The script will create temporary files and may modify the local certificate store.
#>

param(
    [switch]$SkipCleanup,
    [string]$TestModuleName = "TestModule"
)

# Import the module
try {
    Import-Module ".\ModuleBuilder.psm1" -Force -ErrorAction Stop
    Write-Host "✓ ModuleBuilder module loaded successfully" -ForegroundColor Green
}
catch {
    Write-Host "✗ Failed to load ModuleBuilder module: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "Please ensure you're running this script from the ModuleBuilder directory." -ForegroundColor Yellow
    exit 1
}

Write-Host "PowerShell Module Builder - Complete Workflow Example" -ForegroundColor Green
Write-Host "=" * 60 -ForegroundColor Green
Write-Host "Test Module: $TestModuleName" -ForegroundColor Cyan
Write-Host "Skip Cleanup: $SkipCleanup" -ForegroundColor Cyan
Write-Host "=" * 60 -ForegroundColor Green

# Initialize variables for cleanup
$cleanupItems = @()

try {
    # Step 1: Test the signing system
    Write-Host "`nStep 1: Testing the signing system..." -ForegroundColor Yellow
    $testResult = Test-SigningSystem -Verbose
    
    if (-not $testResult.Success) {
        Write-Host "Signing system tests failed. Please check the errors above." -ForegroundColor Red
        Write-Host "This may indicate missing dependencies or configuration issues." -ForegroundColor Yellow
        exit 1
    }
    
    Write-Host "✓ Signing system tests passed!" -ForegroundColor Green

    # Step 2: Create a test certificate
    Write-Host "`nStep 2: Creating a test certificate..." -ForegroundColor Yellow
    $certPath = ".\$TestModuleName-Cert.pfx"
    $cleanupItems += $certPath
    
    $cert = New-CodeSigningCertificate -SubjectName "$TestModuleName Code Signing Certificate" -ValidityPeriod 365 -ExportPath $certPath
    
    if ($cert) {
        Write-Host "✓ Certificate created successfully" -ForegroundColor Green
        Write-Host "  Thumbprint: $($cert.Thumbprint)" -ForegroundColor Cyan
        Write-Host "  Subject: $($cert.Subject)" -ForegroundColor Cyan
        Write-Host "  Certificate file: $certPath" -ForegroundColor Cyan
    } else {
        Write-Host "✗ Failed to create certificate" -ForegroundColor Red
        exit 1
    }

    # Step 3: Create a test module using the module builder
    Write-Host "`nStep 3: Creating a test module structure..." -ForegroundColor Yellow
    $testModulePath = ".\$TestModuleName"
    $cleanupItems += $testModulePath
    
    # Remove existing test module if it exists
    if (Test-Path $testModulePath) {
        Remove-Item $testModulePath -Recurse -Force
        Write-Host "  Removed existing test module" -ForegroundColor Yellow
    }
    
    # Use the module builder to create structure
    $initResult = Initialize-ModuleStructure -ModuleName $TestModuleName -ModulePath $testModulePath -Author "Example Author" -Description "Example module for testing code signing"
    
    if ($initResult.Success) {
        Write-Host "✓ Module structure created successfully" -ForegroundColor Green
        Write-Host "  Module path: $testModulePath" -ForegroundColor Cyan
    } else {
        Write-Host "✗ Failed to create module structure: $($initResult.Error)" -ForegroundColor Red
        exit 1
    }
    
    # Add some example functions
    Write-Host "`nStep 3a: Adding example functions..." -ForegroundColor Yellow
    
    # Public function
    $publicFunction = @"
# Get-Greeting.ps1
function Get-Greeting {
    param(
        [string]`$Name = "World"
    )
    
    return "Hello, `$Name! This is a signed PowerShell module."
}
"@
    
    Set-Content -Path "$testModulePath\Public\Get-Greeting.ps1" -Value $publicFunction -Encoding UTF8
    
    # Private function
    $privateFunction = @"
# Get-CurrentTime.ps1
function Get-CurrentTime {
    return Get-Date -Format "yyyy-MM-dd HH:mm:ss"
}
"@
    
    Set-Content -Path "$testModulePath\Private\Get-CurrentTime.ps1" -Value $privateFunction -Encoding UTF8
    
    # Update the main module file to include private functions
    $moduleContent = @"
# $TestModuleName.psm1
#Requires -Version 7.0

# Import all function files
Get-ChildItem -Path "`$PSScriptRoot\Public" -Filter "*.ps1" -Recurse -ErrorAction SilentlyContinue | ForEach-Object {
    . `$_.FullName
}

Get-ChildItem -Path "`$PSScriptRoot\Private" -Filter "*.ps1" -Recurse -ErrorAction SilentlyContinue | ForEach-Object {
    . `$_.FullName
}

# Export only public functions
Export-ModuleMember -Function Get-Greeting
"@
    
    Set-Content -Path "$testModulePath\$TestModuleName.psm1" -Value $moduleContent -Encoding UTF8
    
    Write-Host "✓ Example functions added successfully" -ForegroundColor Green

    # Step 4: Sign the module files
    Write-Host "`nStep 4: Signing the module files..." -ForegroundColor Yellow
    $backupPath = ".\$TestModuleName-SigningBackups"
    $cleanupItems += $backupPath
    
    $signResult = Sign-ModuleFiles -ModulePath $testModulePath -Thumbprint $cert.Thumbprint -BackupPath $backupPath
    
    if ($signResult.Success) {
        Write-Host "✓ Module files signed successfully" -ForegroundColor Green
        Write-Host "  Files signed: $($signResult.FilesSigned)" -ForegroundColor Cyan
        Write-Host "  Files skipped: $($signResult.FilesSkipped)" -ForegroundColor Cyan
        Write-Host "  Backup path: $backupPath" -ForegroundColor Cyan
    } else {
        Write-Host "✗ Failed to sign module files" -ForegroundColor Red
        Write-Host "  Errors: $($signResult.Errors -join ', ')" -ForegroundColor Red
        Write-Host "  Continuing with unsigned files..." -ForegroundColor Yellow
    }

    # Step 5: Publish the module with signing
    Write-Host "`nStep 5: Publishing the module with signing..." -ForegroundColor Yellow
    $publishResult = Publish-ModuleWithSigning -ModulePath $testModulePath -Author "Example Author" -Description "Example signed module for testing" -SignFiles -Thumbprint $cert.Thumbprint -UnsignAfterPublish -CleanupBackups
    
    if ($publishResult.Success) {
        Write-Host "✓ Module published with signing successfully" -ForegroundColor Green
        Write-Host "  Repository: $($publishResult.PublishingResult.RepositoryName)" -ForegroundColor Cyan
        Write-Host "  Files signed: $($publishResult.SigningResult.FilesSigned)" -ForegroundColor Cyan
        Write-Host "  Files unsigned: $($publishResult.UnsigningResult.FilesUnsigned)" -ForegroundColor Cyan
    } else {
        Write-Host "✗ Failed to publish module with signing" -ForegroundColor Red
        Write-Host "  Errors: $($publishResult.Errors -join ', ')" -ForegroundColor Red
        Write-Host "  Attempting basic publish without signing..." -ForegroundColor Yellow
        
        # Fallback to basic publish
        $basicPublishResult = Publish-ModuleComplete -ModulePath $testModulePath -Author "Example Author" -Description "Example module for testing"
        if ($basicPublishResult.Success) {
            Write-Host "✓ Basic module publish successful" -ForegroundColor Green
        } else {
            Write-Host "✗ Basic module publish also failed" -ForegroundColor Red
        }
    }

    # Step 6: Test the published module
    Write-Host "`nStep 6: Testing the published module..." -ForegroundColor Yellow
    try {
        # Try to install and test the module
        Install-Module -Name $TestModuleName -Repository "LocalRepo" -Force -Scope CurrentUser -ErrorAction Stop
        Import-Module $TestModuleName -Force -ErrorAction Stop
        
        $greeting = Get-Greeting -Name "Code Signing"
        Write-Host "✓ Module test successful: $greeting" -ForegroundColor Green
        
        # Test that private functions are not accessible
        try {
            $time = Get-CurrentTime
            Write-Host "⚠ Private function accessible (this shouldn't happen): $time" -ForegroundColor Yellow
        }
        catch {
            Write-Host "✓ Private function properly hidden" -ForegroundColor Green
        }
        
        # Uninstall the test module
        Uninstall-Module -Name $TestModuleName -Force -ErrorAction SilentlyContinue
        Write-Host "✓ Test module uninstalled" -ForegroundColor Green
    }
    catch {
        Write-Host "✗ Module test failed: $($_.Exception.Message)" -ForegroundColor Red
        Write-Host "  This may be due to repository configuration or module structure issues." -ForegroundColor Yellow
    }

    # Step 7: Demonstrate unsigning (if files were signed)
    if ($signResult.Success) {
        Write-Host "`nStep 7: Demonstrating file unsigning..." -ForegroundColor Yellow
        $unsignResult = Unsign-ModuleFiles -ModulePath $testModulePath -BackupPath $backupPath
        
        if ($unsignResult.Success) {
            Write-Host "✓ Module files unsigned successfully" -ForegroundColor Green
            Write-Host "  Files unsigned: $($unsignResult.FilesUnsigned)" -ForegroundColor Cyan
            Write-Host "  Files skipped: $($unsignResult.FilesSkipped)" -ForegroundColor Cyan
        } else {
            Write-Host "✗ Failed to unsign module files" -ForegroundColor Red
            Write-Host "  Errors: $($unsignResult.Errors -join ', ')" -ForegroundColor Red
        }
    } else {
        Write-Host "`nStep 7: Skipping unsigning (files were not signed)" -ForegroundColor Yellow
    }

    # Step 8: Clean up (unless skipped)
    if (-not $SkipCleanup) {
        Write-Host "`nStep 8: Cleaning up..." -ForegroundColor Yellow
        
        # Clean up all tracked items
        foreach ($item in $cleanupItems) {
            if (Test-Path $item) {
                try {
                    if (Test-Path $item -PathType Container) {
                        Remove-Item $item -Recurse -Force -ErrorAction Stop
                        Write-Host "✓ Cleaned up directory: $item" -ForegroundColor Green
                    } else {
                        Remove-Item $item -Force -ErrorAction Stop
                        Write-Host "✓ Cleaned up file: $item" -ForegroundColor Green
                    }
                }
                catch {
                    Write-Host "⚠ Failed to clean up $item`: $($_.Exception.Message)" -ForegroundColor Yellow
                }
            }
        }
        
        # Remove certificate from store
        if ($cert) {
            try {
                Remove-CertificateFromStore -Thumbprint $cert.Thumbprint -Force
                Write-Host "✓ Certificate removed from store" -ForegroundColor Green
            }
            catch {
                Write-Host "⚠ Failed to remove certificate from store: $($_.Exception.Message)" -ForegroundColor Yellow
            }
        }
        
        Write-Host "✓ Cleanup completed" -ForegroundColor Green
    } else {
        Write-Host "`nStep 8: Skipping cleanup (SkipCleanup parameter specified)" -ForegroundColor Yellow
        Write-Host "  Test files preserved for inspection:" -ForegroundColor Cyan
        foreach ($item in $cleanupItems) {
            if (Test-Path $item) {
                Write-Host "    - $item" -ForegroundColor Cyan
            }
        }
        if ($cert) {
            Write-Host "    - Certificate: $($cert.Thumbprint)" -ForegroundColor Cyan
        }
    }

    Write-Host "`n" + "=" * 60 -ForegroundColor Green
    Write-Host "✓ PowerShell Module Builder workflow completed successfully!" -ForegroundColor Green
    Write-Host "=" * 60 -ForegroundColor Green

}
catch {
    Write-Host "`n✗ Example workflow failed: $($_.Exception.Message)" -ForegroundColor Red
    Write-Host "Stack trace: $($_.ScriptStackTrace)" -ForegroundColor Red
    
    # Attempt cleanup even on failure (unless SkipCleanup is specified)
    if (-not $SkipCleanup) {
        Write-Host "`nAttempting cleanup after failure..." -ForegroundColor Yellow
        foreach ($item in $cleanupItems) {
            if (Test-Path $item) {
                try {
                    if (Test-Path $item -PathType Container) {
                        Remove-Item $item -Recurse -Force -ErrorAction SilentlyContinue
                    } else {
                        Remove-Item $item -Force -ErrorAction SilentlyContinue
                    }
                }
                catch {
                    # Ignore cleanup errors during failure recovery
                }
            }
        }
        
        # Try to remove certificate from store
        if ($cert) {
            try {
                Remove-CertificateFromStore -Thumbprint $cert.Thumbprint -Force -ErrorAction SilentlyContinue
            }
            catch {
                # Ignore certificate cleanup errors during failure recovery
            }
        }
    }
    
    exit 1
}
