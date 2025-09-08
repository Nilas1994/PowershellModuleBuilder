# SimpleTest.ps1
Write-Host "Testing module loading..." -ForegroundColor Green

# Test loading individual function
Write-Host "Loading Get-ModuleFiles function..." -ForegroundColor Yellow
try {
    . .\Public\Get-ModuleFiles.ps1
    Write-Host "✓ Get-ModuleFiles loaded successfully" -ForegroundColor Green
    Get-Command Get-ModuleFiles
} catch {
    Write-Host "✗ Error loading Get-ModuleFiles: $($_.Exception.Message)" -ForegroundColor Red
}

# Test module loading
Write-Host "`nLoading ModuleBuilder module..." -ForegroundColor Yellow
try {
    Import-Module .\ModuleBuilder.psm1 -Force
    Write-Host "✓ Module loaded successfully" -ForegroundColor Green
    Get-Command -Module ModuleBuilder
} catch {
    Write-Host "✗ Error loading module: $($_.Exception.Message)" -ForegroundColor Red
}