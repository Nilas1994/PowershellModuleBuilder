# New-ModuleFromPSM1.ps1
# Creates a signed module package from an existing PSM1 file

function New-ModuleFromPSM1 {
    <#
    .SYNOPSIS
        Creates a signed module package from an existing PSM1 file with isolated working directory.

    .DESCRIPTION
        This function takes an existing PSM1 file and creates a complete signed module package.
        It copies everything to a temporary working directory, signs the files, and packages them
        without touching the original files. Maintains proper Public/Private folder structure.

    .PARAMETER PSM1Path
        Path to the existing PSM1 file to package.

    .PARAMETER ModuleName
        Name for the module package. If not specified, uses the PSM1 filename.

    .PARAMETER Author
        Author of the module.

    .PARAMETER Description
        Description of the module.

    .PARAMETER Version
        Version of the module. Defaults to "1.0.0".

    .PARAMETER OutputPath
        Path where the final module package will be created. If not specified, uses temp directory.

    .PARAMETER SignFiles
        Whether to sign the PowerShell files in the module.

    .PARAMETER CertificateThumbprint
        Thumbprint of the certificate to use for signing. If not specified, creates a new one.

    .PARAMETER KeepWorkingDirectory
        Keep the working directory after completion for inspection.

    .PARAMETER Force
        Overwrite existing files and directories.

    .EXAMPLE
        New-ModuleFromPSM1 -PSM1Path "C:\MyModule\MyModule.psm1" -Author "John Doe" -Description "My awesome module"
        
        Creates a module package from the existing PSM1 file.

    .EXAMPLE
        New-ModuleFromPSM1 -PSM1Path "C:\MyModule\MyModule.psm1" -SignFiles -CertificateThumbprint "ABC123..." -OutputPath "C:\Packages"
        
        Creates a signed module package with specific certificate and output location.

    .OUTPUTS
        PSCustomObject with the module package information.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateScript({Test-Path $_ -PathType Leaf})]
        [string]$PSM1Path,

        [Parameter(Mandatory = $false)]
        [string]$ModuleName,

        [Parameter(Mandatory = $false)]
        [string]$Author = "Unknown",

        [Parameter(Mandatory = $false)]
        [string]$Description = "PowerShell Module",

        [Parameter(Mandatory = $false)]
        [string]$Version = "1.0.0",

        [Parameter(Mandatory = $false)]
        [string]$OutputPath,

        [Parameter(Mandatory = $false)]
        [switch]$SignFiles,

        [Parameter(Mandatory = $false)]
        [string]$CertificateThumbprint,

        [Parameter(Mandatory = $false)]
        [switch]$KeepWorkingDirectory,

        [Parameter(Mandatory = $false)]
        [switch]$Force
    )

    $result = [PSCustomObject]@{
        Success = $false
        ModuleName = $null
        WorkingDirectory = $null
        OutputPath = $null
        FilesProcessed = @()
        FilesSigned = 0
        CertificateThumbprint = $null
        Error = $null
        Timestamp = Get-Date
    }

    try {
        Write-Host "Creating module package from PSM1 file..." -ForegroundColor Green
        Write-Host "Source PSM1: $PSM1Path" -ForegroundColor Cyan

        # Determine module name
        if (-not $ModuleName) {
            $ModuleName = [System.IO.Path]::GetFileNameWithoutExtension($PSM1Path)
        }
        $result.ModuleName = $ModuleName

        # Get source directory
        $sourceDirectory = Split-Path $PSM1Path -Parent
        Write-Host "Source directory: $sourceDirectory" -ForegroundColor Cyan

        # Create working directory
        $workingDirectory = Join-Path $env:TEMP "ModuleBuilder_$ModuleName_$(Get-Date -Format 'yyyyMMdd_HHmmss')"
        $result.WorkingDirectory = $workingDirectory

        if ($PSCmdlet.ShouldProcess($workingDirectory, "Create working directory")) {
            New-Item -Path $workingDirectory -ItemType Directory -Force | Out-Null
            Write-Host "✓ Created working directory: $workingDirectory" -ForegroundColor Green
        }

        # Copy all files from source directory to working directory
        Write-Host "`nCopying files to working directory..." -ForegroundColor Yellow
        $copyResult = Copy-Item -Path "$sourceDirectory\*" -Destination $workingDirectory -Recurse -Force -PassThru
        $result.FilesProcessed = $copyResult | Select-Object -ExpandProperty Name
        Write-Host "✓ Copied $($copyResult.Count) files to working directory" -ForegroundColor Green

        # Ensure proper folder structure exists
        $requiredFolders = @('Public', 'Private')
        foreach ($folder in $requiredFolders) {
            $folderPath = Join-Path $workingDirectory $folder
            if (-not (Test-Path $folderPath)) {
                New-Item -Path $folderPath -ItemType Directory -Force | Out-Null
                Write-Host "✓ Created $folder folder" -ForegroundColor Green
            }
        }

        # Move PowerShell files to appropriate folders based on function definitions
        Write-Host "`nOrganizing PowerShell files..." -ForegroundColor Yellow
        $psFiles = Get-ChildItem -Path $workingDirectory -Filter "*.ps1" -Recurse | Where-Object { $_.Name -ne (Split-Path $PSM1Path -Leaf) }
        
        foreach ($file in $psFiles) {
            $content = Get-Content $file.FullName -Raw -ErrorAction SilentlyContinue
            if ($content) {
                # Check if file contains exported functions (simple heuristic)
                $isPublic = $content -match 'Export-ModuleMember' -or $content -match 'function\s+\w+.*\s*\{' -and $content -notmatch 'private\s+function'
                
                if ($isPublic) {
                    $destination = Join-Path $workingDirectory "Public" $file.Name
                    if ($file.FullName -ne $destination) {
                        Move-Item $file.FullName $destination -Force
                        Write-Host "  → Moved $($file.Name) to Public folder" -ForegroundColor Cyan
                    }
                } else {
                    $destination = Join-Path $workingDirectory "Private" $file.Name
                    if ($file.FullName -ne $destination) {
                        Move-Item $file.FullName $destination -Force
                        Write-Host "  → Moved $($file.Name) to Private folder" -ForegroundColor Cyan
                    }
                }
            }
        }

        # Fix the main PSM1 file to load functions before exporting
        Write-Host "`nFixing PSM1 file structure..." -ForegroundColor Yellow
        $mainPSM1Path = Join-Path $workingDirectory (Split-Path $PSM1Path -Leaf)
        if (Test-Path $mainPSM1Path) {
            # Get the list of public functions to export
            $publicFunctions = @()
            $publicFiles = Get-ChildItem -Path (Join-Path $workingDirectory "Public") -Filter "*.ps1" -ErrorAction SilentlyContinue
            foreach ($file in $publicFiles) {
                $content = Get-Content $file.FullName -Raw -ErrorAction SilentlyContinue
                if ($content) {
                    $functionMatches = [regex]::Matches($content, '(?:^|\s)function\s+([A-Za-z][A-Za-z0-9_-]*)\s*\{', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
                    foreach ($match in $functionMatches) {
                        $functionName = $match.Groups[1].Value
                        if ($functionName -notin $publicFunctions) {
                            $publicFunctions += $functionName
                        }
                    }
                }
            }
            
            # Create a properly structured PSM1 file with explicit function exports
            $exportList = if ($publicFunctions.Count -gt 0) { $publicFunctions -join ', ' } else { '*' }
            $newPSM1Content = @"
# $(Split-Path $PSM1Path -Leaf)
# PowerShell Module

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

# Export public functions
Export-ModuleMember -Function $exportList
"@
            Set-Content -Path $mainPSM1Path -Value $newPSM1Content -Encoding UTF8
            Write-Host "  ✓ Fixed PSM1 file structure with explicit exports: $exportList" -ForegroundColor Green
        }

        # Create or update module manifest
        Write-Host "`nCreating module manifest..." -ForegroundColor Yellow
        $manifestPath = Join-Path $workingDirectory "$ModuleName.psd1"
        
        if ($PSCmdlet.ShouldProcess($manifestPath, "Create module manifest")) {
            # Remove existing manifest if it exists
            if (Test-Path $manifestPath) {
                Remove-Item $manifestPath -Force
            }
            New-ModuleManifestFile -ModulePath $workingDirectory -ModuleName $ModuleName -Author $Author -Description $Description -Version $Version -Force:$Force | Out-Null
            Write-Host "✓ Module manifest created" -ForegroundColor Green
        }

        # Sign files if requested
        if ($SignFiles) {
            Write-Host "`nSigning PowerShell files..." -ForegroundColor Yellow
            
            # Get or create certificate
            if ($CertificateThumbprint) {
                $cert = Get-ChildItem Cert:\CurrentUser\My | Where-Object { $_.Thumbprint -eq $CertificateThumbprint } | Select-Object -First 1
                if (-not $cert) {
                    throw "Certificate with thumbprint $CertificateThumbprint not found"
                }
            } else {
                Write-Host "Creating code signing certificate..." -ForegroundColor Yellow
                $cert = New-CodeSigningCertificate -SubjectName "$ModuleName Code Signing Certificate" -ValidityPeriod 365 -ExportPath (Join-Path $workingDirectory "$ModuleName-Cert.pfx")
                Write-Host "✓ Certificate created: $($cert.Thumbprint)" -ForegroundColor Green
            }
            
            $result.CertificateThumbprint = $cert.Thumbprint

            # Sign all PowerShell files
            $psFilesToSign = Get-ChildItem -Path $workingDirectory -Filter "*.ps1" -Recurse
            $psmFilesToSign = Get-ChildItem -Path $workingDirectory -Filter "*.psm1" -Recurse
            $allFilesToSign = $psFilesToSign + $psmFilesToSign

            foreach ($file in $allFilesToSign) {
                if ($PSCmdlet.ShouldProcess($file.FullName, "Sign PowerShell file")) {
                    $signResult = Sign-PowerShellFile -FilePath $file.FullName -Thumbprint $cert.Thumbprint
                    if ($signResult.Success) {
                        $result.FilesSigned++
                        Write-Host "  ✓ Signed: $($file.Name)" -ForegroundColor Green
                    } else {
                        Write-Warning "  ✗ Failed to sign: $($file.Name) - $($signResult.Error)"
                    }
                }
            }

            Write-Host "✓ Signed $($result.FilesSigned) files" -ForegroundColor Green
        }

        # Create final output directory
        if (-not $OutputPath) {
            $OutputPath = Join-Path $env:TEMP "ModulePackages"
        }
        
        if (-not (Test-Path $OutputPath)) {
            New-Item -Path $OutputPath -ItemType Directory -Force | Out-Null
        }

        $finalModulePath = Join-Path $OutputPath $ModuleName
        $result.OutputPath = $finalModulePath

        if ($PSCmdlet.ShouldProcess($finalModulePath, "Create final module package")) {
            if ((Test-Path $finalModulePath) -and -not $Force) {
                throw "Output directory already exists: $finalModulePath. Use -Force to overwrite."
            }

            if (Test-Path $finalModulePath) {
                Remove-Item $finalModulePath -Recurse -Force
            }

            Copy-Item -Path $workingDirectory -Destination $finalModulePath -Recurse -Force
            Write-Host "✓ Created final module package: $finalModulePath" -ForegroundColor Green
        }

        # Clean up working directory unless requested to keep it
        if (-not $KeepWorkingDirectory) {
            if ($PSCmdlet.ShouldProcess($workingDirectory, "Clean up working directory")) {
                Remove-Item $workingDirectory -Recurse -Force
                Write-Host "✓ Cleaned up working directory" -ForegroundColor Green
            }
        } else {
            Write-Host "✓ Working directory preserved: $workingDirectory" -ForegroundColor Cyan
        }

        $result.Success = $true
        Write-Host "`n✓ Module package created successfully!" -ForegroundColor Green
        Write-Host "  Module: $ModuleName" -ForegroundColor Cyan
        Write-Host "  Output: $finalModulePath" -ForegroundColor Cyan
        Write-Host "  Files processed: $($result.FilesProcessed.Count)" -ForegroundColor Cyan
        if ($SignFiles) {
            Write-Host "  Files signed: $($result.FilesSigned)" -ForegroundColor Cyan
            Write-Host "  Certificate: $($result.CertificateThumbprint)" -ForegroundColor Cyan
        }

        return $result
    }
    catch {
        $result.Error = $_.Exception.Message
        Write-Error "Failed to create module package: $($_.Exception.Message)"
        
        # Clean up working directory on error
        if ($result.WorkingDirectory -and (Test-Path $result.WorkingDirectory)) {
            Remove-Item $result.WorkingDirectory -Recurse -Force -ErrorAction SilentlyContinue
        }
        
        return $result
    }
}
