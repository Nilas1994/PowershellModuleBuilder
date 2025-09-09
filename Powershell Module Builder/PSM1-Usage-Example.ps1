# PSM1-Usage-Example.ps1
# Simple example showing how to use New-ModuleFromPSM1 with existing files

#Requires -Version 7.0

Write-Host "PowerShell Module Builder - PSM1 Usage Example" -ForegroundColor Green
Write-Host "=" * 50 -ForegroundColor Green

# Import the module
Import-Module ".\ModuleBuilder.psm1" -Force

Write-Host "`nThis example shows how to use New-ModuleFromPSM1 with existing PSM1 files:" -ForegroundColor Yellow

Write-Host "`n1. Basic usage (no signing):" -ForegroundColor Cyan
Write-Host @"
   New-ModuleFromPSM1 -PSM1Path "C:\MyModule\MyModule.psm1" -Author "Your Name" -Description "My Module"
"@ -ForegroundColor White

Write-Host "`n2. With code signing:" -ForegroundColor Cyan
Write-Host @"
   New-ModuleFromPSM1 -PSM1Path "C:\MyModule\MyModule.psm1" -Author "Your Name" -Description "My Module" -SignFiles
"@ -ForegroundColor White

Write-Host "`n3. With custom output path and certificate:" -ForegroundColor Cyan
Write-Host @"
   New-ModuleFromPSM1 -PSM1Path "C:\MyModule\MyModule.psm1" -Author "Your Name" -Description "My Module" -SignFiles -CertificateThumbprint "ABC123..." -OutputPath "C:\MyPackages"
"@ -ForegroundColor White

Write-Host "`n4. Keep working directory for inspection:" -ForegroundColor Cyan
Write-Host @"
   New-ModuleFromPSM1 -PSM1Path "C:\MyModule\MyModule.psm1" -Author "Your Name" -Description "My Module" -SignFiles -KeepWorkingDirectory
"@ -ForegroundColor White

Write-Host "`nKey Features:" -ForegroundColor Yellow
Write-Host "✓ Copies everything to temp working directory (never touches originals)" -ForegroundColor Green
Write-Host "✓ Organizes PowerShell files into Public/Private folders" -ForegroundColor Green
Write-Host "✓ Signs all PowerShell files (.ps1, .psm1)" -ForegroundColor Green
Write-Host "✓ Creates proper module manifest" -ForegroundColor Green
Write-Host "✓ Packages everything into final output directory" -ForegroundColor Green
Write-Host "✓ Maintains all original files and folder structure" -ForegroundColor Green

Write-Host "`nThe function will:" -ForegroundColor Yellow
Write-Host "1. Copy your entire module directory to a temp location" -ForegroundColor White
Write-Host "2. Organize .ps1 files into Public/Private folders based on content" -ForegroundColor White
Write-Host "3. Create a proper module manifest (.psd1)" -ForegroundColor White
Write-Host "4. Sign all PowerShell files (if requested)" -ForegroundColor White
Write-Host "5. Package everything into the final output directory" -ForegroundColor White
Write-Host "6. Clean up temp files (unless -KeepWorkingDirectory is used)" -ForegroundColor White

Write-Host "`n" + "=" * 50 -ForegroundColor Green
Write-Host "Ready to use with your existing PSM1 files!" -ForegroundColor Green
Write-Host "=" * 50 -ForegroundColor Green
