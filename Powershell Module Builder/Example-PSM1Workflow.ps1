# Example-PSM1Workflow.ps1
# Example script demonstrating the PSM1-based module creation workflow

#Requires -Version 7.0

<#
.SYNOPSIS
    Example script demonstrating the PSM1-based module creation workflow.

.DESCRIPTION
    This script demonstrates how to create a signed module package from an existing PSM1 file.
    It shows the complete workflow including file organization, signing, and packaging.

.EXAMPLE
    .\Example-PSM1Workflow.ps1
    
    Runs the complete PSM1 workflow example.

.PARAMETER PSM1Path
    Path to an existing PSM1 file to use as example (optional).

.PARAMETER SkipCleanup
    Skip the cleanup phase to keep test files for inspection.

.NOTES
    This script requires the ModuleBuilder module to be loaded.
#>

param(
    [string]$PSM1Path,
    [switch]$SkipCleanup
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

Write-Host "PowerShell Module Builder - PSM1 Workflow Example" -ForegroundColor Green
Write-Host "=" * 60 -ForegroundColor Green

# Initialize variables for cleanup
$cleanupItems = @()

try {
    # Step 1: Create a test PSM1 file and directory structure
    Write-Host "`nStep 1: Creating test PSM1 file and directory..." -ForegroundColor Yellow
    
    $testModuleDir = ".\TestPSM1Module"
    $cleanupItems += $testModuleDir
    
    # Remove existing test directory if it exists
    if (Test-Path $testModuleDir) {
        Remove-Item $testModuleDir -Recurse -Force
    }
    
    # Create test module directory
    New-Item -Path $testModuleDir -ItemType Directory -Force | Out-Null
    New-Item -Path "$testModuleDir\Public" -ItemType Directory -Force | Out-Null
    New-Item -Path "$testModuleDir\Private" -ItemType Directory -Force | Out-Null
    New-Item -Path "$testModuleDir\Data" -ItemType Directory -Force | Out-Null
    
    # Create a main PSM1 file
    $mainPSM1Content = @"
# TestPSM1Module.psm1
#Requires -Version 7.0

# Get the module's root directory
`$ModuleRoot = `$PSScriptRoot

# Import private functions
Get-ChildItem -Path "`$ModuleRoot\Private" -Filter "*.ps1" -Recurse -ErrorAction SilentlyContinue | ForEach-Object {
    . `$_.FullName
}

# Import public functions
Get-ChildItem -Path "`$ModuleRoot\Public" -Filter "*.ps1" -Recurse -ErrorAction SilentlyContinue | ForEach-Object {
    . `$_.FullName
}

# Export all public functions
Export-ModuleMember -Function Get-PublicFunction, Get-AnotherFunction
"@
    
    Set-Content -Path "$testModuleDir\TestPSM1Module.psm1" -Value $mainPSM1Content -Encoding UTF8
    
    # Create some public functions
    $publicFunction1 = @"
# Get-PublicFunction.ps1
function Get-PublicFunction {
    param(
        [string]`$Name = "World"
    )
    
    return "Hello from public function, `$Name!"
}
"@
    
    Set-Content -Path "$testModuleDir\Public\Get-PublicFunction.ps1" -Value $publicFunction1 -Encoding UTF8
    
    $publicFunction2 = @"
# Get-AnotherFunction.ps1
function Get-AnotherFunction {
    param(
        [string]`$Message = "Default message"
    )
    
    return "Another public function says: `$Message"
}
"@
    
    Set-Content -Path "$testModuleDir\Public\Get-AnotherFunction.ps1" -Value $publicFunction2 -Encoding UTF8
    
    # Create some private functions
    $privateFunction = @"
# Get-PrivateHelper.ps1
function Get-PrivateHelper {
    param(
        [string]`$Input
    )
    
    return "Private helper processed: `$Input"
}
"@
    
    Set-Content -Path "$testModuleDir\Private\Get-PrivateHelper.ps1" -Value $privateFunction -Encoding UTF8
    
    # Create some data files
    $dataContent = @"
{
    "ModuleName": "TestPSM1Module",
    "Version": "1.0.0",
    "Description": "Test module created from PSM1"
}
"@
    
    Set-Content -Path "$testModuleDir\Data\ModuleData.json" -Value $dataContent -Encoding UTF8
    
    # Create a README
    $readmeContent = @"
# TestPSM1Module

This is a test module created from a PSM1 file.

## Functions

- Get-PublicFunction
- Get-AnotherFunction

## Private Functions

- Get-PrivateHelper (not exported)
"@
    
    Set-Content -Path "$testModuleDir\README.md" -Value $readmeContent -Encoding UTF8
    
    Write-Host "✓ Test PSM1 module structure created" -ForegroundColor Green
    Write-Host "  Main PSM1: $testModuleDir\TestPSM1Module.psm1" -ForegroundColor Cyan
    Write-Host "  Public functions: 2" -ForegroundColor Cyan
    Write-Host "  Private functions: 1" -ForegroundColor Cyan
    Write-Host "  Data files: 1" -ForegroundColor Cyan

    # Step 2: Use the PSM1 workflow to create a signed module package
    Write-Host "`nStep 2: Creating signed module package from PSM1..." -ForegroundColor Yellow
    
    $psm1Path = "$testModuleDir\TestPSM1Module.psm1"
    $outputPath = ".\ModulePackages"
    $cleanupItems += $outputPath
    
    $packageResult = New-ModuleFromPSM1 -PSM1Path $psm1Path -ModuleName "TestPSM1Module" -Author "PSM1 Example" -Description "Module created from PSM1 file" -SignFiles -OutputPath $outputPath -KeepWorkingDirectory
    
    if ($packageResult.Success) {
        Write-Host "✓ Module package created successfully!" -ForegroundColor Green
        Write-Host "  Module: $($packageResult.ModuleName)" -ForegroundColor Cyan
        Write-Host "  Output: $($packageResult.OutputPath)" -ForegroundColor Cyan
        Write-Host "  Files processed: $($packageResult.FilesProcessed.Count)" -ForegroundColor Cyan
        Write-Host "  Files signed: $($packageResult.FilesSigned)" -ForegroundColor Cyan
        Write-Host "  Certificate: $($packageResult.CertificateThumbprint)" -ForegroundColor Cyan
        Write-Host "  Working directory: $($packageResult.WorkingDirectory)" -ForegroundColor Cyan
    } else {
        Write-Host "✗ Failed to create module package: $($packageResult.Error)" -ForegroundColor Red
        exit 1
    }

    # Step 3: Verify the created package structure
    Write-Host "`nStep 3: Verifying package structure..." -ForegroundColor Yellow
    
    $packagePath = $packageResult.OutputPath
    if (Test-Path $packagePath) {
        Write-Host "✓ Package directory exists: $packagePath" -ForegroundColor Green
        
        # Show directory structure
        Write-Host "`nPackage structure:" -ForegroundColor Cyan
        Get-ChildItem -Path $packagePath -Recurse | ForEach-Object {
            $relativePath = $_.FullName.Replace($packagePath, "").TrimStart('\')
            $indent = "  " * ($relativePath.Split('\').Length - 1)
            $type = if ($_.PSIsContainer) { "📁" } else { "📄" }
            Write-Host "$indent$type $($_.Name)" -ForegroundColor White
        }
        
        # Check for signed files
        $signedFiles = Get-ChildItem -Path $packagePath -Filter "*.ps1" -Recurse | ForEach-Object {
            $sig = Get-AuthenticodeSignature $_.FullName
            if ($sig.Status -in @('Valid', 'UnknownError')) {
                $_
            }
        }
        
        Write-Host "`n✓ Found $($signedFiles.Count) signed PowerShell files" -ForegroundColor Green
        foreach ($file in $signedFiles) {
            $relativePath = $file.FullName.Replace($packagePath, "").TrimStart('\')
            Write-Host "  ✓ $relativePath" -ForegroundColor Cyan
        }
    } else {
        Write-Host "✗ Package directory not found: $packagePath" -ForegroundColor Red
    }

    # Step 4: Test the package by importing it
    Write-Host "`nStep 4: Testing the package..." -ForegroundColor Yellow
    
    try {
        # Import the module from the package
        Import-Module $packagePath -Force -ErrorAction Stop
        Write-Host "✓ Module imported successfully" -ForegroundColor Green
        
        # Test public functions
        $publicResult = Get-PublicFunction -Name "PSM1 Workflow"
        Write-Host "✓ Public function test: $publicResult" -ForegroundColor Green
        
        $anotherResult = Get-AnotherFunction -Message "Testing PSM1 workflow"
        Write-Host "✓ Another function test: $anotherResult" -ForegroundColor Green
        
        # Test that private functions are not accessible
        try {
            $privateResult = Get-PrivateHelper -Input "Test"
            Write-Host "⚠ Private function accessible (unexpected): $privateResult" -ForegroundColor Yellow
        }
        catch {
            Write-Host "✓ Private function properly hidden" -ForegroundColor Green
        }
        
        # Remove the module
        Remove-Module "TestPSM1Module" -Force -ErrorAction SilentlyContinue
        Write-Host "✓ Module testing completed successfully" -ForegroundColor Green
    }
    catch {
        Write-Host "✗ Module testing failed: $($_.Exception.Message)" -ForegroundColor Red
    }

    # Step 5: Clean up (unless skipped)
    if (-not $SkipCleanup) {
        Write-Host "`nStep 5: Cleaning up..." -ForegroundColor Yellow
        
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
        
        Write-Host "✓ Cleanup completed" -ForegroundColor Green
    } else {
        Write-Host "`nStep 5: Skipping cleanup (SkipCleanup parameter specified)" -ForegroundColor Yellow
        Write-Host "  Test files preserved for inspection:" -ForegroundColor Cyan
        foreach ($item in $cleanupItems) {
            if (Test-Path $item) {
                Write-Host "    - $item" -ForegroundColor Cyan
            }
        }
    }

    Write-Host "`n" + "=" * 60 -ForegroundColor Green
    Write-Host "✓ PSM1 workflow example completed successfully!" -ForegroundColor Green
    Write-Host "=" * 60 -ForegroundColor Green

}
catch {
    Write-Host "`n✗ PSM1 workflow example failed: $($_.Exception.Message)" -ForegroundColor Red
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
    }
    
    exit 1
}
