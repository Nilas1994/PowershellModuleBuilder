# Example usage of the simplified ModuleBuilder
Write-Host "ModuleBuilder Usage Examples" -ForegroundColor Green
Write-Host "=" * 50 -ForegroundColor Green

# Import the module
Import-Module ".\ModuleBuilder.psm1" -Force

# Example 1: Basic usage with directory path
Write-Host "`nExample 1: Building from Directory Path" -ForegroundColor Yellow
$result1 = Build-Module -Path ".\ExampleModule"

if ($result1.Success) {
    Write-Host "✓ Example 1 completed successfully!" -ForegroundColor Green
    Write-Host "  Build Directory: $($result1.BuildDirectory)" -ForegroundColor Cyan
    Write-Host "  Files Signed: $($result1.FilesSigned)" -ForegroundColor Cyan
} else {
    Write-Host "✗ Example 1 failed: $($result1.Error)" -ForegroundColor Red
}

# Example 2: Building from PSM1 file path
Write-Host "`nExample 2: Building from PSM1 File Path" -ForegroundColor Yellow
$result2 = Build-Module -Path ".\ExampleModule\ExampleModule.psm1"

if ($result2.Success) {
    Write-Host "✓ Example 2 completed successfully!" -ForegroundColor Green
    Write-Host "  Build Directory: $($result2.BuildDirectory)" -ForegroundColor Cyan
    Write-Host "  Files Signed: $($result2.FilesSigned)" -ForegroundColor Cyan
} else {
    Write-Host "✗ Example 2 failed: $($result2.Error)" -ForegroundColor Red
}

# Example 3: Custom build directory and repository
Write-Host "`nExample 3: Custom Build Directory and Repository" -ForegroundColor Yellow
$customBuildDir = "C:\Temp\MyCustomBuild"
$result3 = Build-Module -Path ".\ExampleModule" -BuildDirectory $customBuildDir -RepositoryName "MyCustomRepo"

if ($result3.Success) {
    Write-Host "✓ Example 3 completed successfully!" -ForegroundColor Green
    Write-Host "  Build Directory: $($result3.BuildDirectory)" -ForegroundColor Cyan
    Write-Host "  Repository: $($result3.RepositoryName)" -ForegroundColor Cyan
} else {
    Write-Host "✗ Example 3 failed: $($result3.Error)" -ForegroundColor Red
}

# Example 4: Using custom configuration
Write-Host "`nExample 4: Using Custom Configuration" -ForegroundColor Yellow
$result4 = Build-Module -Path ".\ExampleModule" -ConfigPath ".\build-config.json"

if ($result4.Success) {
    Write-Host "✓ Example 4 completed successfully!" -ForegroundColor Green
    Write-Host "  Files Signed: $($result4.FilesSigned)" -ForegroundColor Cyan
    Write-Host "  Certificate: $($result4.CertificateThumbprint)" -ForegroundColor Cyan
} else {
    Write-Host "✗ Example 4 failed: $($result4.Error)" -ForegroundColor Red
}

Write-Host "`n" + "=" * 50 -ForegroundColor Green
Write-Host "All examples completed!" -ForegroundColor Green
