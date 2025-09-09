# New-ModuleManifestFile.ps1
# Function to create module manifests with automatic file discovery

function New-ModuleManifestFile {
    <#
    .SYNOPSIS
        Creates a new PowerShell module manifest with automatic file discovery.

    .DESCRIPTION
        This function creates a PowerShell module manifest (.psd1) file for a module,
        automatically discovering and including all PowerShell files in the module directory.
        It scans for public and private functions and includes them in the manifest.

    .PARAMETER ModulePath
        The path to the module directory.

    .PARAMETER ModuleName
        The name of the module. If not specified, uses the directory name.

    .PARAMETER Author
        The author of the module.

    .PARAMETER Description
        Description of the module.

    .PARAMETER Version
        Version of the module. Defaults to "1.0.0".

    .PARAMETER Force
        Overwrite existing manifest file.

    .EXAMPLE
        New-ModuleManifestFile -ModulePath "C:\MyModule" -Author "John Doe" -Description "My awesome module"
        
        Creates a manifest for MyModule with the specified author and description.

    .OUTPUTS
        FileInfo object representing the created manifest file.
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
        [switch]$Force
    )

    try {
        # Determine module name
        if (-not $ModuleName) {
            $ModuleName = Split-Path $ModulePath -Leaf
        }

        # Generate GUID
        $Guid = [System.Guid]::NewGuid().ToString()

        # Check if manifest already exists
        $manifestPath = Join-Path $ModulePath "$ModuleName.psd1"
        if ((Test-Path $manifestPath) -and -not $Force) {
            throw "Manifest file already exists at $manifestPath. Use -Force to overwrite."
        }

        Write-Verbose "Creating manifest for module: $ModuleName"
        Write-Verbose "Module path: $ModulePath"
        Write-Verbose "Manifest path: $manifestPath"

        # Get module files
        Write-Verbose "Scanning module files..."
        $moduleFiles = Get-ModuleFiles -ModulePath $ModulePath
        Write-Verbose "Found $($moduleFiles.AllFiles.Count) PowerShell files"

        # Extract function names from public functions
        $functionsToExport = @()
        foreach ($file in $moduleFiles.PublicFunctions) {
            try {
                $content = Get-Content $file.FullName -Raw -ErrorAction Stop
                # More specific regex to find function definitions (must be at start of line or after whitespace)
                $functionMatches = [regex]::Matches($content, '(?:^|\s)function\s+([A-Za-z][A-Za-z0-9_-]*)\s*\{', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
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

        # Extract cmdlet names (advanced functions with [CmdletBinding])
        $cmdletsToExport = @()
        foreach ($file in $moduleFiles.PublicFunctions) {
            try {
                $content = Get-Content $file.FullName -Raw -ErrorAction Stop
                if ($content -match '\[CmdletBinding\]') {
                    $functionMatches = [regex]::Matches($content, 'function\s+([a-zA-Z_][a-zA-Z0-9_-]*)', [System.Text.RegularExpressions.RegexOptions]::IgnoreCase)
                    foreach ($match in $functionMatches) {
                        $functionName = $match.Groups[1].Value
                        if ($functionName -notin $cmdletsToExport) {
                            $cmdletsToExport += $functionName
                        }
                    }
                }
            }
            catch {
                Write-Warning "Could not read file $($file.FullName): $($_.Exception.Message)"
            }
        }

        # Get all file paths for FileList
        $fileList = @()
        foreach ($file in $moduleFiles.AllFiles) {
            $fileList += $file.RelativePath
        }

        # Add the main module file if it exists
        $mainModulePath = Join-Path $ModulePath "$ModuleName.psm1"
        if (Test-Path $mainModulePath) {
            $fileList += "$ModuleName.psm1"
        }

        # Create the manifest file using the official PowerShell function
        if ($PSCmdlet.ShouldProcess($manifestPath, "Create module manifest")) {
            # Remove existing manifest if Force is specified
            if ($Force -and (Test-Path $manifestPath)) {
                Remove-Item $manifestPath -Force
            }
            
            Microsoft.PowerShell.Core\New-ModuleManifest -Path $manifestPath -RootModule "$ModuleName.psm1" -ModuleVersion $Version -GUID $Guid -Author $Author -CompanyName "Unknown" -Copyright "(c) $Author. All rights reserved." -Description $Description -PowerShellVersion "5.1" -FunctionsToExport $functionsToExport -CmdletsToExport $cmdletsToExport -FileList $fileList

            Write-Verbose "Manifest created successfully at: $manifestPath"
            Write-Verbose "Exported $($functionsToExport.Count) functions and $($cmdletsToExport.Count) cmdlets"
            
            return Get-Item $manifestPath
        }
    }
    catch {
        Write-Error "Failed to create module manifest: $($_.Exception.Message)"
        throw
    }
}
