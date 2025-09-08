# Test-ModuleBuilder.ps1
# Test script for the PowerShell Module Builder

Write-Host "PowerShell Module Builder - Test Script" -ForegroundColor Green
Write-Host "=======================================" -ForegroundColor Green

# Import the module
Write-Host "`nImporting ModuleBuilder module..." -ForegroundColor Yellow
Import-Module .\ModuleBuilder.psm1 -Force

# Test 1: List available functions
Write-Host "`nTest 1: Available functions" -ForegroundColor Cyan
Write-Host "---------------------------" -ForegroundColor Cyan
Get-Command -Module ModuleBuilder | Select-Object Name, CommandType

# Test 2: Scan example module files
Write-Host "`nTest 2: Scanning ExampleModule files" -ForegroundColor Cyan
Write-Host "--------------------------------------" -ForegroundColor Cyan
$files = Get-ModuleFiles -ModulePath ".\ExampleModule"
Write-Host "Found $($files.AllFiles.Count) PowerShell files:" -ForegroundColor White
Write-Host "  - Public Functions: $($files.PublicFunctions.Count)" -ForegroundColor White
Write-Host "  - Private Functions: $($files.PrivateFunctions.Count)" -ForegroundColor White
Write-Host "  - Other Files: $($files.OtherFiles.Count)" -ForegroundColor White

# Test 3: Create manifest for example module
Write-Host "`nTest 3: Creating module manifest" -ForegroundColor Cyan
Write-Host "---------------------------------" -ForegroundColor Cyan
try {
    $manifest = New-ModuleManifestFile -ModulePath ".\ExampleModule" -Author "Test Author" -Description "Example module for testing" -Version "1.0.0" -Force
    Write-Host "✓ Manifest created successfully: $($manifest.FullName)" -ForegroundColor Green
} catch {
    Write-Host "✗ Failed to create manifest: $($_.Exception.Message)" -ForegroundColor Red
}

# Test 4: Complete publishing workflow
Write-Host "`nTest 4: Complete publishing workflow" -ForegroundColor Cyan
Write-Host "------------------------------------" -ForegroundColor Cyan
try {
    $result = Publish-ModuleComplete -ModulePath ".\ExampleModule" -Author "Test Author" -Description "Example module for testing" -Version "1.0.0" -RepositoryName "TestRepo" -CreateManifest -Force
    
    if ($result.Success) {
        Write-Host "✓ Publishing completed successfully!" -ForegroundColor Green
        Write-Host "  Steps completed: $($result.StepsCompleted.Count)" -ForegroundColor White
        Write-Host "  Duration: $($result.Duration.TotalSeconds) seconds" -ForegroundColor White
    } else {
        Write-Host "✗ Publishing failed!" -ForegroundColor Red
        Write-Host "  Errors: $($result.Errors -join '; ')" -ForegroundColor Red
    }
} catch {
    Write-Host "✗ Publishing error: $($_.Exception.Message)" -ForegroundColor Red
}

# Test 5: Verify published module
Write-Host "`nTest 5: Verifying published module" -ForegroundColor Cyan
Write-Host "-----------------------------------" -ForegroundColor Cyan
try {
    $publishedModules = Find-Module -Repository "TestRepo" -ErrorAction SilentlyContinue
    if ($publishedModules) {
        Write-Host "✓ Found modules in TestRepo:" -ForegroundColor Green
        $publishedModules | ForEach-Object { 
            Write-Host "  - $($_.Name) v$($_.Version)" -ForegroundColor White 
        }
    } else {
        Write-Host "⚠ No modules found in TestRepo" -ForegroundColor Yellow
    }
} catch {
    Write-Host "✗ Error checking repository: $($_.Exception.Message)" -ForegroundColor Red
}

Write-Host "`nTest completed!" -ForegroundColor Green
