# Complete-Example.ps1
# Comprehensive example demonstrating all PowerShell Module Builder capabilities

#Requires -Version 7.0

<#
.SYNOPSIS
    Comprehensive example demonstrating all PowerShell Module Builder capabilities.

.DESCRIPTION
    This script demonstrates the complete PowerShell Module Builder functionality including:
    - Module structure creation and management
    - Code signing system (certificate creation, file signing, verification)
    - Module publishing (with and without signing)
    - File integrity testing
    - Backup and restore operations
    - Complete cleanup and error handling

.EXAMPLE
    .\Complete-Example.ps1
    
    Runs the complete demonstration with default settings.

.EXAMPLE
    .\Complete-Example.ps1 -ModuleName "MyTestModule" -SkipCleanup
    
    Creates a module named "MyTestModule" and skips cleanup to preserve files.

.PARAMETER ModuleName
    Name for the test module to create (default: "CompleteExampleModule").

.PARAMETER SkipCleanup
    Skip the cleanup phase to keep test files for inspection.

.PARAMETER SkipSigning
    Skip the code signing demonstration steps.

.PARAMETER SkipPublishing
    Skip the module publishing demonstration steps.

.NOTES
    This script requires the ModuleBuilder module to be loaded.
    The script will create temporary files and may modify the local certificate store.
#>

param(
    [string]$ModuleName = "CompleteExampleModule",
    [switch]$SkipCleanup,
    [switch]$SkipSigning,
    [switch]$SkipPublishing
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

Write-Host "PowerShell Module Builder - Complete Demonstration" -ForegroundColor Green
Write-Host "=" * 70 -ForegroundColor Green
Write-Host "Module Name: $ModuleName" -ForegroundColor Cyan
Write-Host "Skip Cleanup: $SkipCleanup" -ForegroundColor Cyan
Write-Host "Skip Signing: $SkipSigning" -ForegroundColor Cyan
Write-Host "Skip Publishing: $SkipPublishing" -ForegroundColor Cyan
Write-Host "=" * 70 -ForegroundColor Green

# Initialize variables for cleanup
$cleanupItems = @()
$cert = $null

try {
    # Step 1: Test the signing system (if not skipping)
    if (-not $SkipSigning) {
        Write-Host "`nStep 1: Testing the signing system..." -ForegroundColor Yellow
        $testResult = Test-SigningSystem -Verbose
        
        if (-not $testResult.Success) {
            Write-Host "Signing system tests failed. Please check the errors above." -ForegroundColor Red
            Write-Host "This may indicate missing dependencies or configuration issues." -ForegroundColor Yellow
            Write-Host "Continuing without signing capabilities..." -ForegroundColor Yellow
            $SkipSigning = $true
        } else {
            Write-Host "✓ Signing system tests passed!" -ForegroundColor Green
        }
    } else {
        Write-Host "`nStep 1: Skipping signing system test (SkipSigning specified)" -ForegroundColor Yellow
    }

    # Step 2: Create a test certificate (if not skipping signing)
    if (-not $SkipSigning) {
        Write-Host "`nStep 2: Creating a test certificate..." -ForegroundColor Yellow
        $certPath = ".\$ModuleName-Cert.pfx"
        $cleanupItems += $certPath
        
        $cert = New-CodeSigningCertificate -SubjectName "$ModuleName Code Signing Certificate" -ValidityPeriod 365 -ExportPath $certPath
        
        if ($cert) {
            Write-Host "✓ Certificate created successfully" -ForegroundColor Green
            Write-Host "  Thumbprint: $($cert.Thumbprint)" -ForegroundColor Cyan
            Write-Host "  Subject: $($cert.Subject)" -ForegroundColor Cyan
            Write-Host "  Certificate file: $certPath" -ForegroundColor Cyan
        } else {
            Write-Host "✗ Failed to create certificate" -ForegroundColor Red
            Write-Host "Continuing without signing capabilities..." -ForegroundColor Yellow
            $SkipSigning = $true
        }
    } else {
        Write-Host "`nStep 2: Skipping certificate creation (SkipSigning specified)" -ForegroundColor Yellow
    }

    # Step 3: Create a comprehensive test module
    Write-Host "`nStep 3: Creating a comprehensive test module..." -ForegroundColor Yellow
    $testModulePath = ".\$ModuleName"
    $cleanupItems += $testModulePath
    
    # Remove existing test module if it exists
    if (Test-Path $testModulePath) {
        Remove-Item $testModulePath -Recurse -Force
        Write-Host "  Removed existing test module" -ForegroundColor Yellow
    }
    
    # Use the module builder to create structure
    $initResult = Initialize-ModuleStructure -ModuleName $ModuleName -ModulePath $testModulePath -Author "Complete Example Author" -Description "Comprehensive example module demonstrating all ModuleBuilder capabilities"
    
    if ($initResult.Success) {
        Write-Host "✓ Module structure created successfully" -ForegroundColor Green
        Write-Host "  Module path: $testModulePath" -ForegroundColor Cyan
    } else {
        Write-Host "✗ Failed to create module structure: $($initResult.Error)" -ForegroundColor Red
        exit 1
    }
    
    # Add comprehensive example functions
    Write-Host "`nStep 3a: Adding comprehensive example functions..." -ForegroundColor Yellow
    
    # Public function 1: Get-Greeting
    $publicFunction1 = @"
# Get-Greeting.ps1
function Get-Greeting {
    param(
        [string]`$Name = "World",
        [string]`$Language = "English"
    )
    
    `$greetings = @{
        English = "Hello"
        Spanish = "Hola"
        French = "Bonjour"
        German = "Hallo"
    }
    
    `$greeting = `$greetings[`$Language]
    if (-not `$greeting) {
        `$greeting = `$greetings.English
    }
    
    return "`$greeting, `$Name! This is a signed PowerShell module."
}
"@
    
    Set-Content -Path "$testModulePath\Public\Get-Greeting.ps1" -Value $publicFunction1 -Encoding UTF8
    
    # Public function 2: Get-ModuleInfo
    $publicFunction2 = @"
# Get-ModuleInfo.ps1
function Get-ModuleInfo {
    param(
        [string]`$ModuleName = "`$((Get-Module).Name -join ', ')"
    )
    
    return @{
        ModuleName = `$ModuleName
        PowerShellVersion = `$PSVersionTable.PSVersion
        Platform = `$PSVersionTable.Platform
        OS = `$PSVersionTable.OS
        Timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
    }
}
"@
    
    Set-Content -Path "$testModulePath\Public\Get-ModuleInfo.ps1" -Value $publicFunction2 -Encoding UTF8
    
    # Private function 1: Get-CurrentTime
    $privateFunction1 = @"
# Get-CurrentTime.ps1
function Get-CurrentTime {
    return Get-Date -Format "yyyy-MM-dd HH:mm:ss"
}
"@
    
    Set-Content -Path "$testModulePath\Private\Get-CurrentTime.ps1" -Value $privateFunction1 -Encoding UTF8
    
    # Private function 2: Test-FileIntegrity
    $privateFunction2 = @"
# Test-FileIntegrity.ps1
function Test-FileIntegrity {
    param(
        [string]`$FilePath
    )
    
    if (-not (Test-Path `$FilePath)) {
        return `$false
    }
    
    try {
        `$content = Get-Content `$FilePath -Raw
        return `$content.Length -gt 0
    }
    catch {
        return `$false
    }
}
"@
    
    Set-Content -Path "$testModulePath\Private\Test-FileIntegrity.ps1" -Value $privateFunction2 -Encoding UTF8
    
    # Update the main module file
    $moduleContent = @"
# $ModuleName.psm1
#Requires -Version 7.0

# Import all function files
Get-ChildItem -Path "`$PSScriptRoot\Public" -Filter "*.ps1" -Recurse -ErrorAction SilentlyContinue | ForEach-Object {
    . `$_.FullName
}

Get-ChildItem -Path "`$PSScriptRoot\Private" -Filter "*.ps1" -Recurse -ErrorAction SilentlyContinue | ForEach-Object {
    . `$_.FullName
}

# Export only public functions
Export-ModuleMember -Function Get-Greeting, Get-ModuleInfo
"@
    
    Set-Content -Path "$testModulePath\$ModuleName.psm1" -Value $moduleContent -Encoding UTF8
    
    Write-Host "✓ Comprehensive example functions added successfully" -ForegroundColor Green

    # Step 4: Demonstrate file operations
    Write-Host "`nStep 4: Demonstrating file operations..." -ForegroundColor Yellow
    
    # Get module files
    $moduleFiles = Get-ModuleFiles -ModulePath $testModulePath
    Write-Host "✓ Module files discovered:" -ForegroundColor Green
    foreach ($file in $moduleFiles) {
        Write-Host "  - $($file.Name) ($($file.Type))" -ForegroundColor Cyan
    }
    
    # Test file integrity
    Write-Host "`n  Testing file integrity..." -ForegroundColor Yellow
    foreach ($file in $moduleFiles) {
        $integrity = Test-FileIntegrity -FilePath $file.FullName
        if ($integrity) {
            Write-Host "  ✓ $($file.Name) - Integrity OK" -ForegroundColor Green
        } else {
            Write-Host "  ✗ $($file.Name) - Integrity FAILED" -ForegroundColor Red
        }
    }

    # Step 5: Sign the module files (if not skipping)
    if (-not $SkipSigning -and $cert) {
        Write-Host "`nStep 5: Signing the module files..." -ForegroundColor Yellow
        $backupPath = ".\$ModuleName-SigningBackups"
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
    } else {
        Write-Host "`nStep 5: Skipping file signing (SkipSigning specified or no certificate)" -ForegroundColor Yellow
    }

    # Step 6: Publish the module (if not skipping)
    if (-not $SkipPublishing) {
        Write-Host "`nStep 6: Publishing the module..." -ForegroundColor Yellow
        
        if (-not $SkipSigning -and $cert) {
            # Publish with signing
            $publishResult = Publish-ModuleWithSigning -ModulePath $testModulePath -Author "Complete Example Author" -Description "Comprehensive example module for testing" -SignFiles -Thumbprint $cert.Thumbprint -UnsignAfterPublish -CleanupBackups
            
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
                $basicPublishResult = Publish-ModuleComplete -ModulePath $testModulePath -Author "Complete Example Author" -Description "Comprehensive example module for testing"
                if ($basicPublishResult.Success) {
                    Write-Host "✓ Basic module publish successful" -ForegroundColor Green
                } else {
                    Write-Host "✗ Basic module publish also failed" -ForegroundColor Red
                }
            }
        } else {
            # Publish without signing
            $publishResult = Publish-ModuleComplete -ModulePath $testModulePath -Author "Complete Example Author" -Description "Comprehensive example module for testing"
            
            if ($publishResult.Success) {
                Write-Host "✓ Module published successfully" -ForegroundColor Green
                Write-Host "  Repository: $($publishResult.RepositoryName)" -ForegroundColor Cyan
            } else {
                Write-Host "✗ Failed to publish module" -ForegroundColor Red
                Write-Host "  Errors: $($publishResult.Errors -join ', ')" -ForegroundColor Red
            }
        }
    } else {
        Write-Host "`nStep 6: Skipping module publishing (SkipPublishing specified)" -ForegroundColor Yellow
    }

    # Step 7: Test the module functionality
    Write-Host "`nStep 7: Testing the module functionality..." -ForegroundColor Yellow
    try {
        # Import the module directly for testing
        Import-Module "$testModulePath\$ModuleName.psm1" -Force -ErrorAction Stop
        
        # Test public functions
        $greeting = Get-Greeting -Name "Complete Example" -Language "English"
        Write-Host "✓ Get-Greeting test: $greeting" -ForegroundColor Green
        
        $moduleInfo = Get-ModuleInfo -ModuleName $ModuleName
        Write-Host "✓ Get-ModuleInfo test: Module info retrieved" -ForegroundColor Green
        Write-Host "  PowerShell Version: $($moduleInfo.PowerShellVersion)" -ForegroundColor Cyan
        Write-Host "  Platform: $($moduleInfo.Platform)" -ForegroundColor Cyan
        
        # Test that private functions are not accessible
        try {
            $time = Get-CurrentTime
            Write-Host "⚠ Private function accessible (this shouldn't happen): $time" -ForegroundColor Yellow
        }
        catch {
            Write-Host "✓ Private function properly hidden" -ForegroundColor Green
        }
        
        # Remove the module
        Remove-Module $ModuleName -Force -ErrorAction SilentlyContinue
        Write-Host "✓ Module testing completed successfully" -ForegroundColor Green
    }
    catch {
        Write-Host "✗ Module testing failed: $($_.Exception.Message)" -ForegroundColor Red
        Write-Host "  This may be due to module structure or function issues." -ForegroundColor Yellow
    }

    # Step 8: Demonstrate unsigning (if files were signed)
    if (-not $SkipSigning -and $cert) {
        Write-Host "`nStep 8: Demonstrating file unsigning..." -ForegroundColor Yellow
        $backupPath = ".\$ModuleName-SigningBackups"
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
        Write-Host "`nStep 8: Skipping unsigning (SkipSigning specified or files not signed)" -ForegroundColor Yellow
    }

    # Step 9: Clean up (unless skipped)
    if (-not $SkipCleanup) {
        Write-Host "`nStep 9: Cleaning up..." -ForegroundColor Yellow
        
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
        Write-Host "`nStep 9: Skipping cleanup (SkipCleanup parameter specified)" -ForegroundColor Yellow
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

    Write-Host "`n" + "=" * 70 -ForegroundColor Green
    Write-Host "✓ PowerShell Module Builder complete demonstration finished successfully!" -ForegroundColor Green
    Write-Host "=" * 70 -ForegroundColor Green

}
catch {
    Write-Host "`n✗ Complete example failed: $($_.Exception.Message)" -ForegroundColor Red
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
