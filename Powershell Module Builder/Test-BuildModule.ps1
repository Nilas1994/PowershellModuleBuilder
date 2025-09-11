# Test script for the simplified ModuleBuilder
Write-Host "Testing ModuleBuilder..." -ForegroundColor Green

# Import the module
Import-Module ".\ModuleBuilder.psm1" -Force

# Test 1: With directory path (auto-generated build directory)
if (Test-Path ".\ExampleModule") {
    Write-Host "`nTest 1: Building ExampleModule from directory..." -ForegroundColor Yellow
    
    $result1 = Build-Module -Path ".\ExampleModule"
    
    if ($result1.Success) {
        Write-Host "✓ Test 1 successful!" -ForegroundColor Green
        Write-Host "  Build Directory: $($result1.BuildDirectory)" -ForegroundColor Cyan
        Write-Host "  Files Signed: $($result1.FilesSigned)" -ForegroundColor Cyan
        Write-Host "  Certificate: $($result1.CertificateThumbprint)" -ForegroundColor Cyan
    } else {
        Write-Host "✗ Test 1 failed: $($result1.Error)" -ForegroundColor Red
    }
} else {
    Write-Host "ExampleModule not found. Please ensure it exists." -ForegroundColor Yellow
}

# Test 2: With PSM1 file path (auto-generated build directory)
if (Test-Path ".\ExampleModule\ExampleModule.psm1") {
    Write-Host "`nTest 2: Building ExampleModule from PSM1 file..." -ForegroundColor Yellow
    
    $result2 = Build-Module -Path ".\ExampleModule\ExampleModule.psm1"
    
    if ($result2.Success) {
        Write-Host "✓ Test 2 successful!" -ForegroundColor Green
        Write-Host "  Build Directory: $($result2.BuildDirectory)" -ForegroundColor Cyan
        Write-Host "  Files Signed: $($result2.FilesSigned)" -ForegroundColor Cyan
        Write-Host "  Certificate: $($result2.CertificateThumbprint)" -ForegroundColor Cyan
    } else {
        Write-Host "✗ Test 2 failed: $($result2.Error)" -ForegroundColor Red
    }
} else {
    Write-Host "ExampleModule.psm1 not found. Please ensure it exists." -ForegroundColor Yellow
}

# Test 3: With Force parameter (overwrite existing directory)
if (Test-Path ".\ExampleModule") {
    Write-Host "`nTest 3: Building with Force parameter..." -ForegroundColor Yellow
    
    $result3 = Build-Module -Path ".\ExampleModule" -Force
    
    if ($result3.Success) {
        Write-Host "✓ Test 3 successful!" -ForegroundColor Green
        Write-Host "  Build Directory: $($result3.BuildDirectory)" -ForegroundColor Cyan
        Write-Host "  Files Signed: $($result3.FilesSigned)" -ForegroundColor Cyan
    } else {
        Write-Host "✗ Test 3 failed: $($result3.Error)" -ForegroundColor Red
    }
} else {
    Write-Host "ExampleModule not found. Please ensure it exists." -ForegroundColor Yellow
}

Write-Host "`nTest completed." -ForegroundColor Green
