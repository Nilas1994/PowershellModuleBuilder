# Publish-Module-Simple.ps1
# Simple PowerShell module publishing solution for PowerShell 7+

function Publish-ModuleToLocalRepo {
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory = $true)]
        [string]$ModulePath,
        [Parameter(Mandatory = $false)]
        [string]$ModuleName,
        [Parameter(Mandatory = $false)]
        [string]$Author = "Unknown",
        [Parameter(Mandatory = $false)]
        [string]$Description = "PowerShell Module",
        [Parameter(Mandatory = $false)]
        [string]$Version = "1.0.0",
        [Parameter(Mandatory = $false)]
        [string]$RepositoryName = "LocalRepo",
        [Parameter(Mandatory = $false)]
        [string]$RepositoryPath,
        [Parameter(Mandatory = $false)]
        [switch]$Force,
        [Parameter(Mandatory = $false)]
        [switch]$CreateManifest
    )

    # Step 1: Determine module name
    if (-not $ModuleName) {
        $ModuleName = Split-Path $ModulePath -Leaf
    }

    Write-Host "Starting module publishing workflow for: $ModuleName" -ForegroundColor Green
    Write-Host "Module Path: $ModulePath" -ForegroundColor Cyan

    # Step 2: Scan module structure
    Write-Host "`nStep 1: Scanning module structure..." -ForegroundColor Yellow
    $allPsFiles = Get-ChildItem -Path $ModulePath -Filter "*.ps1" -Recurse -File
    $publicFiles = $allPsFiles | Where-Object { $_.FullName -like "*\Public\*" }
    $privateFiles = $allPsFiles | Where-Object { $_.FullName -like "*\Private\*" }
    
    Write-Host "  ✓ Found $($allPsFiles.Count) PowerShell files" -ForegroundColor Green
    Write-Host "    - Public Functions: $($publicFiles.Count)" -ForegroundColor White
    Write-Host "    - Private Functions: $($privateFiles.Count)" -ForegroundColor White

    # Step 3: Create manifest if requested
    $manifestPath = Join-Path $ModulePath "$ModuleName.psd1"
    if ($CreateManifest -or -not (Test-Path $manifestPath)) {
        Write-Host "`nStep 2: Creating module manifest..." -ForegroundColor Yellow
        
        # Extract function names from public files
        $functionsToExport = @()
        foreach ($file in $publicFiles) {
            $content = Get-Content $file.FullName -Raw -ErrorAction SilentlyContinue
            if ($content) {
                $functionMatches = [regex]::Matches($content, 'function\s+([a-zA-Z_][a-zA-Z0-9_-]*)', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
                foreach ($match in $functionMatches) {
                    $functionName = $match.Groups[1].Value
                    if ($functionName -notin $functionsToExport) {
                        $functionsToExport += $functionName
                    }
                }
            }
        }

        # Create manifest
        New-ModuleManifest -Path $manifestPath -RootModule "$ModuleName.psm1" -ModuleVersion $Version -GUID ([System.Guid]::NewGuid().ToString()) -Author $Author -CompanyName "Unknown" -Copyright "(c) $Author. All rights reserved." -Description $Description -PowerShellVersion "7.0" -FunctionsToExport $functionsToExport

        Write-Host "  ✓ Manifest created successfully" -ForegroundColor Green
        Write-Host "    - Exported $($functionsToExport.Count) functions" -ForegroundColor White
    }

    # Step 4: Set up local repository
    Write-Host "`nStep 3: Setting up local repository..." -ForegroundColor Yellow
    
    if (-not $RepositoryPath) {
        $RepositoryPath = Join-Path $env:TEMP "PowerShellLocalRepo"
    }

    if (-not (Test-Path $RepositoryPath)) {
        New-Item -Path $RepositoryPath -ItemType Directory -Force | Out-Null
        Write-Host "  ✓ Created repository directory: $RepositoryPath" -ForegroundColor Green
    } else {
        Write-Host "  ✓ Repository directory exists: $RepositoryPath" -ForegroundColor Green
    }

    $existingRepo = Get-PSRepository -Name $RepositoryName -ErrorAction SilentlyContinue
    if (-not $existingRepo) {
        Register-PSRepository -Name $RepositoryName -SourceLocation $RepositoryPath -PublishLocation $RepositoryPath -InstallationPolicy Trusted
        Write-Host "  ✓ Registered repository: $RepositoryName" -ForegroundColor Green
    } else {
        Write-Host "  ✓ Repository already registered: $RepositoryName" -ForegroundColor Green
    }

    # Step 5: Publish module
    Write-Host "`nStep 4: Publishing module to repository..." -ForegroundColor Yellow
    
    $publishParams = @{
        Path = $ModulePath
        Repository = $RepositoryName
        NuGetApiKey = "LocalRepoKey"
    }

    if ($Force) {
        $publishParams.Force = $true
    }

    if ($PSCmdlet.ShouldProcess($ModuleName, "Publish to repository $RepositoryName")) {
        Publish-Module @publishParams
        Write-Host "  ✓ Module published successfully to $RepositoryName" -ForegroundColor Green
    }

    # Step 6: Verify publication
    Write-Host "`nStep 5: Verifying publication..." -ForegroundColor Yellow
    $publishedModule = Find-Module -Name $ModuleName -Repository $RepositoryName -ErrorAction SilentlyContinue
    if ($publishedModule) {
        Write-Host "  ✓ Module found in repository" -ForegroundColor Green
        Write-Host "    - Published Version: $($publishedModule.Version)" -ForegroundColor White
        Write-Host "    - Repository: $($publishedModule.Repository)" -ForegroundColor White
    } else {
        Write-Host "  ⚠ Module not found in repository after publishing" -ForegroundColor Yellow
    }

    Write-Host "`n✓ Module publishing completed!" -ForegroundColor Green
}
