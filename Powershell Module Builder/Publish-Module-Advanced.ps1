# Publish-Module-Advanced.ps1
# Advanced PowerShell module publishing solution with full manifest support

function Publish-ModuleToLocalRepo {
    <#
    .SYNOPSIS
        Advanced workflow to publish a PowerShell module to a local repository with full manifest support.

    .DESCRIPTION
        This function provides a complete workflow to publish a PowerShell module with comprehensive
        manifest creation, file detection, and metadata handling. It uses the full New-ModuleManifest
        capabilities and ensures all necessary files are included in the NuGet package.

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

    .PARAMETER CompanyName
        Company name for the module.

    .PARAMETER Copyright
        Copyright information.

    .PARAMETER Tags
        Tags for the module.

    .PARAMETER ProjectUri
        Project URI for the module.

    .PARAMETER LicenseUri
        License URI for the module.

    .PARAMETER IconUri
        Icon URI for the module.

    .PARAMETER ReleaseNotes
        Release notes for the module.

    .PARAMETER RepositoryName
        The name of the local repository. If not specified, uses "LocalRepo".

    .PARAMETER RepositoryPath
        The path to the local repository. If not specified, creates a default local repository.

    .PARAMETER Force
        Force operations even if files already exist.

    .PARAMETER CreateManifest
        Create or update the module manifest before publishing.

    .EXAMPLE
        Publish-ModuleToLocalRepo -ModulePath "C:\MyModule" -Author "John Doe" -Description "My awesome module"
        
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
        [string]$CompanyName = "Unknown",

        [Parameter(Mandatory = $false)]
        [string]$Copyright,

        [Parameter(Mandatory = $false)]
        [string[]]$Tags = @(),

        [Parameter(Mandatory = $false)]
        [string]$ProjectUri,

        [Parameter(Mandatory = $false)]
        [string]$LicenseUri,

        [Parameter(Mandatory = $false)]
        [string]$IconUri,

        [Parameter(Mandatory = $false)]
        [string]$ReleaseNotes,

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

        Write-Host "Starting advanced module publishing workflow for: $ModuleName" -ForegroundColor Green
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

        # Step 2: Comprehensive module structure analysis
        Write-Host "`nStep 1: Analyzing module structure..." -ForegroundColor Yellow
        try {
            # Get all files in the module directory
            $allFiles = Get-ChildItem -Path $ModulePath -Recurse -File
            $psFiles = $allFiles | Where-Object { $_.Extension -eq '.ps1' }
            $psmFiles = $allFiles | Where-Object { $_.Extension -eq '.psm1' }
            $psdFiles = $allFiles | Where-Object { $_.Extension -eq '.psd1' }
            $publicFiles = $psFiles | Where-Object { $_.FullName -like "*\Public\*" }
            $privateFiles = $psFiles | Where-Object { $_.FullName -like "*\Private\*" }
            $otherFiles = $allFiles | Where-Object { $_.Extension -notin @('.ps1', '.psm1', '.psd1') }
            
            $result.StepsCompleted += "Module structure analyzed"
            Write-Host "  ✓ Found $($allFiles.Count) total files" -ForegroundColor Green
            Write-Host "    - PowerShell Scripts (.ps1): $($psFiles.Count)" -ForegroundColor White
            Write-Host "    - Module Files (.psm1): $($psmFiles.Count)" -ForegroundColor White
            Write-Host "    - Manifest Files (.psd1): $($psdFiles.Count)" -ForegroundColor White
            Write-Host "    - Public Functions: $($publicFiles.Count)" -ForegroundColor White
            Write-Host "    - Private Functions: $($privateFiles.Count)" -ForegroundColor White
            Write-Host "    - Other Files: $($otherFiles.Count)" -ForegroundColor White

            # Analyze file types for manifest
            $fileList = @()
            $nestedModules = @()
            $requiredModules = @()
            $requiredAssemblies = @()
            $scriptsToProcess = @()
            $typesToProcess = @()
            $formatsToProcess = @()

            foreach ($file in $allFiles) {
                $relativePath = $file.FullName.Substring($ModulePath.Length + 1)
                # Include all files in FileList (let PowerShell handle validation)
                $fileList += $relativePath

                # Categorize files for manifest
                switch ($file.Extension.ToLower()) {
                    '.psm1' {
                        if ($file.Name -ne "$ModuleName.psm1") {
                            $nestedModules += $relativePath
                        }
                    }
                    '.psd1' {
                        if ($file.Name -ne "$ModuleName.psd1") {
                            $nestedModules += $relativePath
                        }
                    }
                    '.dll' {
                        $requiredAssemblies += $relativePath
                    }
                    '.ps1xml' {
                        if ($file.Name -like "*.types.ps1xml") {
                            $typesToProcess += $relativePath
                        } elseif ($file.Name -like "*.format.ps1xml") {
                            $formatsToProcess += $relativePath
                        }
                    }
                    '.ps1' {
                        if ($file.Name -like "Initialize*" -or $file.Name -like "Start*") {
                            $scriptsToProcess += $relativePath
                        }
                    }
                }
            }

            Write-Host "  ✓ File analysis complete:" -ForegroundColor Green
            Write-Host "    - Files for manifest: $($fileList.Count)" -ForegroundColor White
            Write-Host "    - Nested modules: $($nestedModules.Count)" -ForegroundColor White
            Write-Host "    - Required assemblies: $($requiredAssemblies.Count)" -ForegroundColor White
            Write-Host "    - Scripts to process: $($scriptsToProcess.Count)" -ForegroundColor White
            Write-Host "    - Types to process: $($typesToProcess.Count)" -ForegroundColor White
            Write-Host "    - Formats to process: $($formatsToProcess.Count)" -ForegroundColor White

        }
        catch {
            $errorMsg = "Failed to analyze module structure: $($_.Exception.Message)"
            Write-Host "  ✗ $errorMsg" -ForegroundColor Red
            $result.Errors += $errorMsg
            return $result
        }

        # Step 3: Extract function information
        Write-Host "`nStep 2: Extracting function information..." -ForegroundColor Yellow
        try {
            $functionsToExport = @()
            $cmdletsToExport = @()
            $variablesToExport = @()
            $aliasesToExport = @()

            # Extract from public files
            foreach ($file in $publicFiles) {
                $content = Get-Content $file.FullName -Raw -ErrorAction SilentlyContinue
                if ($content) {
                    # Extract function names with simple regex
                    $functionMatches = [regex]::Matches($content, 'function\s+([a-zA-Z_][a-zA-Z0-9_-]*)', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
                    foreach ($match in $functionMatches) {
                        $functionName = $match.Groups[1].Value
                        if ($functionName -notin $functionsToExport) {
                            $functionsToExport += $functionName
                        }
                    }

                    # Extract cmdlets (advanced functions with [CmdletBinding])
                    if ($content -match '\[CmdletBinding\]') {
                        $cmdletMatches = [regex]::Matches($content, 'function\s+([a-zA-Z_][a-zA-Z0-9_-]*)', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
                        foreach ($match in $cmdletMatches) {
                            $cmdletName = $match.Groups[1].Value
                            if ($cmdletName -notin $cmdletsToExport) {
                                $cmdletsToExport += $cmdletName
                            }
                        }
                    }

                    # Extract variables (if any are exported)
                    $variableMatches = [regex]::Matches($content, 'Export-ModuleMember\s+-Variable\s+([^-\s][^,\s]*)', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
                    foreach ($match in $variableMatches) {
                        $variableName = $match.Groups[1].Value
                        if ($variableName -notin $variablesToExport) {
                            $variablesToExport += $variableName
                        }
                    }

                    # Extract aliases
                    $aliasMatches = [regex]::Matches($content, 'Export-ModuleMember\s+-Alias\s+([^-\s][^,\s]*)', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
                    foreach ($match in $aliasMatches) {
                        $aliasName = $match.Groups[1].Value
                        if ($aliasName -notin $aliasesToExport) {
                            $aliasesToExport += $aliasName
                        }
                    }
                }
            }

            $result.StepsCompleted += "Function information extracted"
            Write-Host "  ✓ Function analysis complete:" -ForegroundColor Green
            Write-Host "    - Functions to export: $($functionsToExport.Count)" -ForegroundColor White
            Write-Host "    - Cmdlets to export: $($cmdletsToExport.Count)" -ForegroundColor White
            Write-Host "    - Variables to export: $($variablesToExport.Count)" -ForegroundColor White
            Write-Host "    - Aliases to export: $($aliasesToExport.Count)" -ForegroundColor White

        }
        catch {
            $errorMsg = "Failed to extract function information: $($_.Exception.Message)"
            Write-Host "  ✗ $errorMsg" -ForegroundColor Red
            $result.Errors += $errorMsg
            return $result
        }

        # Step 4: Check for existing manifest
        $manifestPath = Join-Path $ModulePath "$ModuleName.psd1"
        $hasManifest = Test-Path $manifestPath

        if ($hasManifest) {
            Write-Host "`nStep 3: Found existing manifest at $manifestPath" -ForegroundColor Yellow
            $result.StepsCompleted += "Existing manifest found"
        } else {
            Write-Host "`nStep 3: No manifest found" -ForegroundColor Yellow
            $result.Warnings += "No manifest found at $manifestPath"
        }

        # Step 5: Create or update manifest with full metadata
        if ($CreateManifest -or -not $hasManifest) {
            Write-Host "`nStep 4: Creating comprehensive module manifest..." -ForegroundColor Yellow
            try {
                # Set default copyright if not provided
                if (-not $Copyright) {
                    $Copyright = "(c) $Author. All rights reserved."
                }

                # Create manifest with full metadata
                $manifestParams = @{
                    Path = $manifestPath
                    RootModule = "$ModuleName.psm1"
                    ModuleVersion = $Version
                    GUID = [System.Guid]::NewGuid().ToString()
                    Author = $Author
                    CompanyName = $CompanyName
                    Copyright = $Copyright
                    Description = $Description
                    PowerShellVersion = "7.0"
                    CompatiblePSEditions = @('Desktop', 'Core')
                    FunctionsToExport = $functionsToExport
                    CmdletsToExport = $cmdletsToExport
                    VariablesToExport = $variablesToExport
                    AliasesToExport = $aliasesToExport
                    FileList = $fileList
                }

                # Add optional parameters if provided
                if ($nestedModules.Count -gt 0) {
                    $manifestParams.NestedModules = $nestedModules
                }
                if ($requiredAssemblies.Count -gt 0) {
                    $manifestParams.RequiredAssemblies = $requiredAssemblies
                }
                if ($scriptsToProcess.Count -gt 0) {
                    $manifestParams.ScriptsToProcess = $scriptsToProcess
                }
                if ($typesToProcess.Count -gt 0) {
                    $manifestParams.TypesToProcess = $typesToProcess
                }
                if ($formatsToProcess.Count -gt 0) {
                    $manifestParams.FormatsToProcess = $formatsToProcess
                }

                # Create the manifest
                New-ModuleManifest @manifestParams

                # Add PSData if any metadata is provided
                if ($Tags.Count -gt 0 -or $ProjectUri -or $LicenseUri -or $IconUri -or $ReleaseNotes) {
                    $manifestContent = Get-Content $manifestPath -Raw
                    $psDataContent = @"
    PrivateData = @{
        PSData = @{
"@
                    if ($Tags.Count -gt 0) {
                        $tagString = $Tags | ForEach-Object { "'$_'" } | Join-String -Separator ', '
                        $psDataContent += "`n            Tags = @($tagString)"
                    }
                    if ($ProjectUri) {
                        $psDataContent += "`n            ProjectUri = '$ProjectUri'"
                    }
                    if ($LicenseUri) {
                        $psDataContent += "`n            LicenseUri = '$LicenseUri'"
                    }
                    if ($IconUri) {
                        $psDataContent += "`n            IconUri = '$IconUri'"
                    }
                    if ($ReleaseNotes) {
                        $psDataContent += "`n            ReleaseNotes = '$ReleaseNotes'"
                    }
                    $psDataContent += @"

        }
    }
"@
                    $manifestContent = $manifestContent -replace '}$', $psDataContent
                    Set-Content -Path $manifestPath -Value $manifestContent -Encoding UTF8
                }

                $result.StepsCompleted += "Comprehensive manifest created"
                Write-Host "  ✓ Manifest created successfully with full metadata" -ForegroundColor Green
                Write-Host "    - Exported $($functionsToExport.Count) functions" -ForegroundColor White
                Write-Host "    - Exported $($cmdletsToExport.Count) cmdlets" -ForegroundColor White
                Write-Host "    - Included $($fileList.Count) files" -ForegroundColor White
                Write-Host "    - Nested modules: $($nestedModules.Count)" -ForegroundColor White
                Write-Host "    - Required assemblies: $($requiredAssemblies.Count)" -ForegroundColor White

            }
            catch {
                $errorMsg = "Failed to create manifest: $($_.Exception.Message)"
                Write-Host "  ✗ $errorMsg" -ForegroundColor Red
                $result.Errors += $errorMsg
                return $result
            }
        } else {
            Write-Host "`nStep 4: Skipping manifest creation (using existing)" -ForegroundColor Yellow
            $result.StepsCompleted += "Using existing manifest"
        }

        # Step 6: Validate manifest
        Write-Host "`nStep 5: Validating module manifest..." -ForegroundColor Yellow
        try {
            $manifest = Test-ModuleManifest -Path $manifestPath
            $result.StepsCompleted += "Manifest validation completed"
            Write-Host "  ✓ Manifest validation successful" -ForegroundColor Green
            Write-Host "    - Module Version: $($manifest.Version)" -ForegroundColor White
            Write-Host "    - PowerShell Version: $($manifest.PowerShellVersion)" -ForegroundColor White
            Write-Host "    - Functions to Export: $($manifest.ExportedFunctions.Count)" -ForegroundColor White
            Write-Host "    - Cmdlets to Export: $($manifest.ExportedCmdlets.Count)" -ForegroundColor White
            Write-Host "    - Files in manifest: $($manifest.FileList.Count)" -ForegroundColor White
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

        # Step 7: Set up local repository
        Write-Host "`nStep 6: Setting up local repository..." -ForegroundColor Yellow
        try {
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

            $result.RepositoryPath = $RepositoryPath
            $result.StepsCompleted += "Local repository setup completed"
        }
        catch {
            $errorMsg = "Failed to setup repository: $($_.Exception.Message)"
            Write-Host "  ✗ $errorMsg" -ForegroundColor Red
            $result.Errors += $errorMsg
            return $result
        }

        # Step 8: Publish module
        Write-Host "`nStep 7: Publishing module to repository..." -ForegroundColor Yellow
        try {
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

        # Step 9: Verify publication
        Write-Host "`nStep 8: Verifying publication..." -ForegroundColor Yellow
        try {
            $publishedModule = Find-Module -Name $ModuleName -Repository $RepositoryName -ErrorAction SilentlyContinue
            if ($publishedModule) {
                $result.StepsCompleted += "Publication verified"
                Write-Host "  ✓ Module found in repository" -ForegroundColor Green
                Write-Host "    - Published Version: $($publishedModule.Version)" -ForegroundColor White
                Write-Host "    - Repository: $($publishedModule.Repository)" -ForegroundColor White
                Write-Host "    - Published Date: $($publishedModule.PublishedDate)" -ForegroundColor White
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
        $result | Add-Member -NotePropertyName "Duration" -NotePropertyValue ($result.EndTime - $result.StartTime) -Force

        Write-Host "`n" + "="*60 -ForegroundColor Green
        if ($result.Success) {
            Write-Host "✓ Advanced module publishing completed successfully!" -ForegroundColor Green
        } else {
            Write-Host "✗ Advanced module publishing completed with errors" -ForegroundColor Red
        }
        Write-Host "Duration: $($result.Duration.TotalSeconds) seconds" -ForegroundColor Cyan
        Write-Host "Steps completed: $($result.StepsCompleted.Count)" -ForegroundColor Cyan
        if ($result.Errors.Count -gt 0) {
            Write-Host "Errors: $($result.Errors.Count)" -ForegroundColor Red
        }
        if ($result.Warnings.Count -gt 0) {
            Write-Host "Warnings: $($result.Warnings.Count)" -ForegroundColor Yellow
        }
        Write-Host "="*60 -ForegroundColor Green

        return $result
    }
    catch {
        Write-Error "Critical error in advanced publishing workflow: $($_.Exception.Message)"
        $result.Success = $false
        $result.Errors += "Critical error: $($_.Exception.Message)"
        return $result
    }
}
