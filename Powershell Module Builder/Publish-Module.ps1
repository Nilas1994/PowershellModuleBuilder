# Publish-Module.ps1
# Complete PowerShell module publishing solution for PowerShell 7+

function Publish-Module {
    <#
    .SYNOPSIS
        Complete workflow to publish a PowerShell module to a local repository.

    .DESCRIPTION
        This function provides a complete step-by-step workflow to publish a PowerShell module.
        It handles module discovery, manifest creation/validation, repository setup, and publishing.
        Uses official PowerShell functions and ensures proper module metadata.

    .PARAMETER ModulePath
        The path to the module directory to publish.

    .PARAMETER ModuleName
        The name of the module. If not specified, uses the directory name.

    .PARAMETER Author
        The author of the module.

    .PARAMETER Description
        Description of the module.

    .PARAMETER Version
        Version of the module. Defaults to "1.0.0".

    .PARAMETER RepositoryName
        The name of the local repository. If not specified, uses "LocalRepo".

    .PARAMETER RepositoryPath
        The path to the local repository. If not specified, creates a default local repository.

    .PARAMETER Force
        Force operations even if files already exist.

    .PARAMETER CreateManifest
        Create or update the module manifest before publishing.

    .EXAMPLE
        Publish-Module -ModulePath "C:\MyModule" -Author "John Doe" -Description "My module"
        
        Publishes MyModule with the specified author and description.

    .OUTPUTS
        PSCustomObject with complete publishing results.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateScript({Test-Path $_ -PathType Container})]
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

    try {
        # Step 1: Determine module name and validate path
        if (-not $ModuleName) {
            $ModuleName = Split-Path $ModulePath -Leaf
        }

        Write-Host "Starting module publishing workflow for: $ModuleName" -ForegroundColor Green
        Write-Host "Module Path: $ModulePath" -ForegroundColor Cyan

        $result = [PSCustomObject]@{
            ModuleName = $ModuleName
            ModulePath = $ModulePath
            Author = $Author
            Description = $Description
            Version = $Version
            RepositoryName = $RepositoryName
            RepositoryPath = $RepositoryPath
            StepsCompleted = @()
            Errors = @()
            Warnings = @()
            Success = $false
            StartTime = Get-Date
            EndTime = $null
        }

        # Step 2: Scan module structure
        Write-Host "`nStep 1: Scanning module structure..." -ForegroundColor Yellow
        try {
            # Get all PowerShell files
            $allPsFiles = Get-ChildItem -Path $ModulePath -Filter "*.ps1" -Recurse -File
            $publicFiles = $allPsFiles | Where-Object { $_.FullName -like "*\Public\*" }
            $privateFiles = $allPsFiles | Where-Object { $_.FullName -like "*\Private\*" }
            
            $result.StepsCompleted += "Module structure scanned"
            Write-Host "  ✓ Found $($allPsFiles.Count) PowerShell files" -ForegroundColor Green
            Write-Host "    - Public Functions: $($publicFiles.Count)" -ForegroundColor White
            Write-Host "    - Private Functions: $($privateFiles.Count)" -ForegroundColor White
            Write-Host "    - Other Files: $(($allPsFiles.Count - $publicFiles.Count - $privateFiles.Count))" -ForegroundColor White
        }
        catch {
            $errorMsg = "Failed to scan module structure: $($_.Exception.Message)"
            Write-Host "  ✗ $errorMsg" -ForegroundColor Red
            $result.Errors += $errorMsg
            return $result
        }

        # Step 3: Check for existing manifest
        $manifestPath = Join-Path $ModulePath "$ModuleName.psd1"
        $hasManifest = Test-Path $manifestPath

        if ($hasManifest) {
            Write-Host "`nStep 2: Found existing manifest at $manifestPath" -ForegroundColor Yellow
            $result.StepsCompleted += "Existing manifest found"
        } else {
            Write-Host "`nStep 2: No manifest found" -ForegroundColor Yellow
            $result.Warnings += "No manifest found at $manifestPath"
        }

        # Step 4: Create or update manifest if requested
        if ($CreateManifest -or -not $hasManifest) {
            Write-Host "`nStep 3: Creating/updating module manifest..." -ForegroundColor Yellow
            try {
                # Extract function names from public files
                $functionsToExport = @()
                foreach ($file in $publicFiles) {
                    try {
                        $content = Get-Content $file.FullName -Raw -ErrorAction Stop
                        $functionMatches = [regex]::Matches($content, 'function\s+([a-zA-Z_][a-zA-Z0-9_-]*)', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
                        foreach ($match in $functionMatches) {
                            $functionName = $match.Groups[1].Value
                            if ($functionName -notin $functionsToExport) {
                                $functionsToExport += $functionName
                            }
                        }
                    }
                    catch {
                        Write-Warning "Could not read file $($file.FullName): $($_.Exception.Message)"
                    }
                }

                # Create manifest using official PowerShell function
                New-ModuleManifest -Path $manifestPath -RootModule "$ModuleName.psm1" -ModuleVersion $Version -GUID ([System.Guid]::NewGuid().ToString()) -Author $Author -CompanyName "Unknown" -Copyright "(c) $Author. All rights reserved." -Description $Description -PowerShellVersion "7.0" -FunctionsToExport $functionsToExport -Force:$Force

                $result.StepsCompleted += "Module manifest created/updated"
                Write-Host "  ✓ Manifest created/updated successfully" -ForegroundColor Green
                Write-Host "    - Exported $($functionsToExport.Count) functions" -ForegroundColor White
            }
            catch {
                $errorMsg = "Failed to create manifest: $($_.Exception.Message)"
                Write-Host "  ✗ $errorMsg" -ForegroundColor Red
                $result.Errors += $errorMsg
                return $result
            }
        } else {
            Write-Host "`nStep 3: Skipping manifest creation (using existing)" -ForegroundColor Yellow
            $result.StepsCompleted += "Using existing manifest"
        }

        # Step 5: Validate manifest
        Write-Host "`nStep 4: Validating module manifest..." -ForegroundColor Yellow
        try {
            $manifest = Test-ModuleManifest -Path $manifestPath
            $result.StepsCompleted += "Manifest validation completed"
            Write-Host "  ✓ Manifest validation successful" -ForegroundColor Green
            Write-Host "    - Module Version: $($manifest.Version)" -ForegroundColor White
            Write-Host "    - PowerShell Version: $($manifest.PowerShellVersion)" -ForegroundColor White
            Write-Host "    - Functions to Export: $($manifest.ExportedFunctions.Count)" -ForegroundColor White
        }
        catch {
            $errorMsg = "Manifest validation failed: $($_.Exception.Message)"
            Write-Host "  ✗ $errorMsg" -ForegroundColor Red
            $result.Errors += $errorMsg
            if (-not $Force) {
                return $result
            } else {
                Write-Host "  ⚠ Continuing despite validation failure (Force specified)" -ForegroundColor Yellow
                $result.Warnings += $errorMsg
            }
        }

        # Step 6: Set up local repository
        Write-Host "`nStep 5: Setting up local repository..." -ForegroundColor Yellow
        try {
            # Set default repository path if not provided
            if (-not $RepositoryPath) {
                $RepositoryPath = Join-Path $env:TEMP "PowerShellLocalRepo"
            }

            # Create repository directory if it doesn't exist
            if (-not (Test-Path $RepositoryPath)) {
                New-Item -Path $RepositoryPath -ItemType Directory -Force | Out-Null
                Write-Host "  ✓ Created repository directory: $RepositoryPath" -ForegroundColor Green
            } else {
                Write-Host "  ✓ Repository directory exists: $RepositoryPath" -ForegroundColor Green
            }

            # Check if repository is registered
            $existingRepo = Get-PSRepository -Name $RepositoryName -ErrorAction SilentlyContinue
            if (-not $existingRepo) {
                Register-PSRepository -Name $RepositoryName -SourceLocation $RepositoryPath -PublishLocation $RepositoryPath -InstallationPolicy Trusted
                Write-Host "  ✓ Registered repository: $RepositoryName" -ForegroundColor Green
            } else {
                Write-Host "  ✓ Repository already registered: $RepositoryName" -ForegroundColor Green
            }

            $result.RepositoryPath = $RepositoryPath
            $result.StepsCompleted += "Local repository setup completed"
        }
        catch {
            $errorMsg = "Failed to setup repository: $($_.Exception.Message)"
            Write-Host "  ✗ $errorMsg" -ForegroundColor Red
            $result.Errors += $errorMsg
            return $result
        }

        # Step 7: Publish module
        Write-Host "`nStep 6: Publishing module to repository..." -ForegroundColor Yellow
        try {
            $publishParams = @{
                Path = $ModulePath
                Repository = $RepositoryName
                NuGetApiKey = "LocalRepoKey"
                Verbose = $VerbosePreference
            }

            if ($Force) {
                $publishParams.Force = $true
            }

            if ($PSCmdlet.ShouldProcess($ModuleName, "Publish to repository $RepositoryName")) {
                Publish-Module @publishParams
                $result.StepsCompleted += "Module published successfully"
                Write-Host "  ✓ Module published successfully to $RepositoryName" -ForegroundColor Green
            }
        }
        catch {
            $errorMsg = "Failed to publish module: $($_.Exception.Message)"
            Write-Host "  ✗ $errorMsg" -ForegroundColor Red
            $result.Errors += $errorMsg
            return $result
        }

        # Step 8: Verify publication
        Write-Host "`nStep 7: Verifying publication..." -ForegroundColor Yellow
        try {
            $publishedModule = Find-Module -Name $ModuleName -Repository $RepositoryName -ErrorAction SilentlyContinue
            if ($publishedModule) {
                $result.StepsCompleted += "Publication verified"
                Write-Host "  ✓ Module found in repository" -ForegroundColor Green
                Write-Host "    - Published Version: $($publishedModule.Version)" -ForegroundColor White
                Write-Host "    - Repository: $($publishedModule.Repository)" -ForegroundColor White
            } else {
                $result.Warnings += "Module not found in repository after publishing"
                Write-Host "  ⚠ Module not found in repository after publishing" -ForegroundColor Yellow
            }
        }
        catch {
            $result.Warnings += "Could not verify publication: $($_.Exception.Message)"
            Write-Host "  ⚠ Could not verify publication: $($_.Exception.Message)" -ForegroundColor Yellow
        }

        # Final result
        $result.Success = ($result.Errors.Count -eq 0)
        $result.EndTime = Get-Date
        $result.Duration = $result.EndTime - $result.StartTime

        Write-Host "`n" + "="*50 -ForegroundColor Green
        if ($result.Success) {
            Write-Host "✓ Module publishing completed successfully!" -ForegroundColor Green
        } else {
            Write-Host "✗ Module publishing completed with errors" -ForegroundColor Red
        }
        Write-Host "Duration: $($result.Duration.TotalSeconds) seconds" -ForegroundColor Cyan
        Write-Host "Steps completed: $($result.StepsCompleted.Count)" -ForegroundColor Cyan
        if ($result.Errors.Count -gt 0) {
            Write-Host "Errors: $($result.Errors.Count)" -ForegroundColor Red
        }
        if ($result.Warnings.Count -gt 0) {
            Write-Host "Warnings: $($result.Warnings.Count)" -ForegroundColor Yellow
        }
        Write-Host "="*50 -ForegroundColor Green

        return $result
    }
    catch {
        Write-Error "Critical error in publishing workflow: $($_.Exception.Message)"
        $result.Success = $false
        $result.Errors += "Critical error: $($_.Exception.Message)"
        return $result
    }
}
