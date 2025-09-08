# Test-Advanced-Publishing.ps1
# Comprehensive test of the advanced module publishing with all New-ModuleManifest parameters

Write-Host "PowerShell Module Builder - Advanced Publishing Test" -ForegroundColor Green
Write-Host "=====================================================" -ForegroundColor Green

# Load the advanced publishing function
. .\Publish-Module-Advanced.ps1

# Test 1: Publish with comprehensive metadata (Version 1.0.0)
Write-Host "`nTest 1: Publishing ExampleModule v1.0.0 with comprehensive metadata" -ForegroundColor Cyan
Write-Host "---------------------------------------------------------------" -ForegroundColor Cyan

$result1 = Publish-ModuleToLocalRepo -ModulePath ".\ExampleModule" -Author "John Doe" -Description "A comprehensive example PowerShell module for testing and demonstration purposes" -Version "1.0.0" -CompanyName "Acme Corporation" -Copyright "(c) 2024 Acme Corporation. All rights reserved." -Tags @("PowerShell", "Module", "Example", "Testing", "Automation") -ProjectUri "https://github.com/johndoe/examplemodule" -LicenseUri "https://opensource.org/licenses/MIT" -IconUri "https://raw.githubusercontent.com/johndoe/examplemodule/main/icon.png" -ReleaseNotes "Initial release with basic greeting and preference functionality" -RepositoryName "TestRepo" -CreateManifest -Force

if ($result1.Success) {
    Write-Host "✓ Version 1.0.0 published successfully!" -ForegroundColor Green
} else {
    Write-Host "✗ Version 1.0.0 failed: $($result1.Errors -join '; ')" -ForegroundColor Red
}

# Test 2: Publish with updated version (Version 1.1.0)
Write-Host "`nTest 2: Publishing ExampleModule v1.1.0 with updated metadata" -ForegroundColor Cyan
Write-Host "---------------------------------------------------------------" -ForegroundColor Cyan

# Update the module with some changes
$updatedModuleContent = @"
# ExampleModule.psm1
# Example PowerShell Module - Updated Version

#Requires -Version 7.0

# Export all functions
Export-ModuleMember -Function *

# Get the module's root directory
`$ModuleRoot = `$PSScriptRoot

# Import private functions
Get-ChildItem -Path "`$ModuleRoot\Private" -Filter "*.ps1" -Recurse | ForEach-Object {
    . `$_.FullName
}

# Import public functions
Get-ChildItem -Path "`$ModuleRoot\Public" -Filter "*.ps1" -Recurse | ForEach-Object {
    . `$_.FullName
}

# Module variables
`$script:ModuleVersion = "1.1.0"
`$script:ModuleAuthor = "John Doe"
"@

Set-Content -Path ".\ExampleModule\ExampleModule.psm1" -Value $updatedModuleContent -Encoding UTF8

$result2 = Publish-ModuleToLocalRepo -ModulePath ".\ExampleModule" -Author "John Doe" -Description "A comprehensive example PowerShell module for testing and demonstration purposes - Updated with new features" -Version "1.1.0" -CompanyName "Acme Corporation" -Copyright "(c) 2024 Acme Corporation. All rights reserved." -Tags @("PowerShell", "Module", "Example", "Testing", "Automation", "Updated") -ProjectUri "https://github.com/johndoe/examplemodule" -LicenseUri "https://opensource.org/licenses/MIT" -IconUri "https://raw.githubusercontent.com/johndoe/examplemodule/main/icon.png" -ReleaseNotes "Version 1.1.0 - Added module variables and improved functionality" -RepositoryName "TestRepo" -CreateManifest -Force

if ($result2.Success) {
    Write-Host "✓ Version 1.1.0 published successfully!" -ForegroundColor Green
} else {
    Write-Host "✗ Version 1.1.0 failed: $($result2.Errors -join '; ')" -ForegroundColor Red
}

# Test 3: Publish with major version (Version 2.0.0)
Write-Host "`nTest 3: Publishing ExampleModule v2.0.0 with major version update" -ForegroundColor Cyan
Write-Host "---------------------------------------------------------------" -ForegroundColor Cyan

# Update the module with major changes
$majorVersionContent = @"
# ExampleModule.psm1
# Example PowerShell Module - Major Version 2.0

#Requires -Version 7.0

# Export all functions
Export-ModuleMember -Function *

# Get the module's root directory
`$ModuleRoot = `$PSScriptRoot

# Import private functions
Get-ChildItem -Path "`$ModuleRoot\Private" -Filter "*.ps1" -Recurse | ForEach-Object {
    . `$_.FullName
}

# Import public functions
Get-ChildItem -Path "`$ModuleRoot\Public" -Filter "*.ps1" -Recurse | ForEach-Object {
    . `$_.FullName
}

# Module variables - Major version 2.0
`$script:ModuleVersion = "2.0.0"
`$script:ModuleAuthor = "John Doe"
`$script:ModuleFeatures = @("Greeting", "Preferences", "Validation", "MultiLanguage")
"@

Set-Content -Path ".\ExampleModule\ExampleModule.psm1" -Value $majorVersionContent -Encoding UTF8

$result3 = Publish-ModuleToLocalRepo -ModulePath ".\ExampleModule" -Author "John Doe" -Description "A comprehensive example PowerShell module for testing and demonstration purposes - Major version 2.0 with enhanced features" -Version "2.0.0" -CompanyName "Acme Corporation" -Copyright "(c) 2024 Acme Corporation. All rights reserved." -Tags @("PowerShell", "Module", "Example", "Testing", "Automation", "MajorVersion", "Enhanced") -ProjectUri "https://github.com/johndoe/examplemodule" -LicenseUri "https://opensource.org/licenses/MIT" -IconUri "https://raw.githubusercontent.com/johndoe/examplemodule/main/icon.png" -ReleaseNotes "Version 2.0.0 - Major release with enhanced features, improved performance, and new module variables" -RepositoryName "TestRepo" -CreateManifest -Force

if ($result3.Success) {
    Write-Host "✓ Version 2.0.0 published successfully!" -ForegroundColor Green
} else {
    Write-Host "✗ Version 2.0.0 failed: $($result3.Errors -join '; ')" -ForegroundColor Red
}

# Test 4: Verify all versions are available
Write-Host "`nTest 4: Verifying all published versions" -ForegroundColor Cyan
Write-Host "----------------------------------------" -ForegroundColor Cyan

try {
    $allVersions = Find-Module -Name "ExampleModule" -Repository "TestRepo" -AllVersions
    if ($allVersions) {
        Write-Host "✓ Found $($allVersions.Count) versions of ExampleModule:" -ForegroundColor Green
        $allVersions | Sort-Object Version | ForEach-Object { 
            Write-Host "  - Version $($_.Version) - Published: $($_.PublishedDate)" -ForegroundColor White 
        }
    } else {
        Write-Host "⚠ No versions found in TestRepo" -ForegroundColor Yellow
    }
} catch {
    Write-Host "✗ Error checking versions: $($_.Exception.Message)" -ForegroundColor Red
}

# Test 5: Test manifest content
Write-Host "`nTest 5: Examining generated manifest content" -ForegroundColor Cyan
Write-Host "---------------------------------------------" -ForegroundColor Cyan

try {
    $manifestPath = ".\ExampleModule\ExampleModule.psd1"
    if (Test-Path $manifestPath) {
        $manifestContent = Get-Content $manifestPath -Raw
        Write-Host "✓ Manifest file exists and contains:" -ForegroundColor Green
        
        # Check for key manifest elements
        $manifestChecks = @(
            @{Name="ModuleVersion"; Pattern="ModuleVersion\s*=\s*'2\.0\.0'"},
            @{Name="Author"; Pattern="Author\s*=\s*'John Doe'"},
            @{Name="CompanyName"; Pattern="CompanyName\s*=\s*'Acme Corporation'"},
            @{Name="Description"; Pattern="Description\s*=\s*'.*comprehensive.*'"},
            @{Name="Copyright"; Pattern="Copyright\s*=\s*'.*2024.*'"},
            @{Name="Tags"; Pattern="Tags\s*=\s*@\("},
            @{Name="ProjectUri"; Pattern="ProjectUri\s*=\s*'https://github.com'"},
            @{Name="LicenseUri"; Pattern="LicenseUri\s*=\s*'https://opensource.org'"},
            @{Name="IconUri"; Pattern="IconUri\s*=\s*'https://raw.githubusercontent.com'"},
            @{Name="ReleaseNotes"; Pattern="ReleaseNotes\s*=\s*'.*Version 2\.0\.0.*'"},
            @{Name="FunctionsToExport"; Pattern="FunctionsToExport\s*=\s*@\("},
            @{Name="FileList"; Pattern="FileList\s*=\s*@\("}
        )
        
        foreach ($check in $manifestChecks) {
            if ($manifestContent -match $check.Pattern) {
                Write-Host "  ✓ $($check.Name): Found" -ForegroundColor Green
            } else {
                Write-Host "  ✗ $($check.Name): Not found" -ForegroundColor Red
            }
        }
    } else {
        Write-Host "✗ Manifest file not found" -ForegroundColor Red
    }
} catch {
    Write-Host "✗ Error examining manifest: $($_.Exception.Message)" -ForegroundColor Red
}

# Test 6: Test module installation and functionality
Write-Host "`nTest 6: Testing module installation and functionality" -ForegroundColor Cyan
Write-Host "-----------------------------------------------------" -ForegroundColor Cyan

try {
    # Install the latest version
    Install-Module -Name "ExampleModule" -Repository "TestRepo" -Force -Scope CurrentUser
    Write-Host "✓ Module installed successfully" -ForegroundColor Green
    
    # Import and test
    Import-Module ExampleModule -Force
    Write-Host "✓ Module imported successfully" -ForegroundColor Green
    
    # Test functions
    $greeting = Get-Greeting -Name "TestUser" -TimeOfDay "Afternoon"
    Write-Host "✓ Get-Greeting function works: $greeting" -ForegroundColor Green
    
    $preferences = Set-UserPreference -DefaultGreeting "Formal" -Language "Spanish" -PassThru
    Write-Host "✓ Set-UserPreference function works: $($preferences.DefaultGreeting)" -ForegroundColor Green
    
    # Show available functions
    $functions = Get-Command -Module ExampleModule
    Write-Host "✓ Available functions: $($functions.Count)" -ForegroundColor Green
    $functions | ForEach-Object { Write-Host "  - $($_.Name)" -ForegroundColor White }
    
} catch {
    Write-Host "✗ Error testing module: $($_.Exception.Message)" -ForegroundColor Red
}

Write-Host "`n" + "="*60 -ForegroundColor Green
Write-Host "Advanced Publishing Test Completed!" -ForegroundColor Green
Write-Host "="*60 -ForegroundColor Green

