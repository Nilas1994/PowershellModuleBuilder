# Initialize-ModuleStructure.ps1
# Function to initialize a new module structure

function Initialize-ModuleStructure {
    <#
    .SYNOPSIS
        Initializes a new PowerShell module structure with standard directories.

    .DESCRIPTION
        This function creates a new PowerShell module directory structure with the standard
        Public and Private folders, and optionally creates a basic module file and manifest.

    .PARAMETER ModuleName
        The name of the module to create.

    .PARAMETER ModulePath
        The path where the module should be created. If not specified, uses current directory.

    .PARAMETER Author
        The author of the module.

    .PARAMETER Description
        Description of the module.

    .PARAMETER Version
        Version of the module. Defaults to "1.0.0".

    .PARAMETER CreateManifest
        Create a basic module manifest.

    .PARAMETER CreateModuleFile
        Create a basic module (.psm1) file.

    .PARAMETER Force
        Overwrite existing module directory.

    .EXAMPLE
        Initialize-ModuleStructure -ModuleName "MyModule" -Author "John Doe" -Description "My awesome module"
        
        Creates a new module structure for MyModule with author and description.

    .OUTPUTS
        PSCustomObject with the created module information.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory = $true)]
        [string]$ModuleName,

        [Parameter(Mandatory = $false)]
        [string]$ModulePath = ".",

        [Parameter(Mandatory = $false)]
        [string]$Author = "Unknown",

        [Parameter(Mandatory = $false)]
        [string]$Description = "PowerShell Module",

        [Parameter(Mandatory = $false)]
        [string]$Version = "1.0.0",

        [Parameter(Mandatory = $false)]
        [switch]$CreateManifest = $true,

        [Parameter(Mandatory = $false)]
        [switch]$CreateModuleFile = $true,

        [Parameter(Mandatory = $false)]
        [switch]$Force
    )

    try {
        # Validate module name
        if ($ModuleName -match '[<>:"/\\|?*]') {
            throw "Module name contains invalid characters. Module names cannot contain: < > : "" / \ | ? *"
        }

        # Create full module path
        $fullModulePath = Join-Path $ModulePath $ModuleName

        # Check if module directory already exists
        if ((Test-Path $fullModulePath) -and -not $Force) {
            throw "Module directory already exists at $fullModulePath. Use -Force to overwrite."
        }

        if ($PSCmdlet.ShouldProcess($fullModulePath, "Create module directory structure")) {
            Write-Verbose "Creating module structure for: $ModuleName"
            Write-Verbose "Module path: $fullModulePath"

            # Create module directory
            if ($Force -and (Test-Path $fullModulePath)) {
                Remove-Item $fullModulePath -Recurse -Force
            }
            New-Item -Path $fullModulePath -ItemType Directory -Force | Out-Null

            # Create standard directories
            $directories = @('Public', 'Private', 'Data', 'Tests', 'Docs')
            foreach ($dir in $directories) {
                $dirPath = Join-Path $fullModulePath $dir
                New-Item -Path $dirPath -ItemType Directory -Force | Out-Null
                Write-Verbose "Created directory: $dir"
            }

            # Create .gitignore file
            $gitignoreContent = @"
# PowerShell Module .gitignore

# Module files
*.psm1
*.psd1

# Build artifacts
Build/
Output/
*.nupkg

# IDE files
.vscode/
.vs/
*.swp
*.swo

# OS files
.DS_Store
Thumbs.db

# Logs
*.log

# Temporary files
*.tmp
*.temp
"@
            $gitignorePath = Join-Path $fullModulePath ".gitignore"
            Set-Content -Path $gitignorePath -Value $gitignoreContent -Encoding UTF8
            Write-Verbose "Created .gitignore file"

            # Create README.md
            $readmeContent = @"
# $ModuleName

$Description

## Installation

\`\`\`powershell
Install-Module -Name $ModuleName -Repository LocalRepo
\`\`\`

## Usage

\`\`\`powershell
Import-Module $ModuleName
\`\`\`

## Functions

- Add your function documentation here

## Author

$Author

## Version

$Version
"@
            $readmePath = Join-Path $fullModulePath "README.md"
            Set-Content -Path $readmePath -Value $readmeContent -Encoding UTF8
            Write-Verbose "Created README.md file"

            # Create module file if requested
            if ($CreateModuleFile) {
                $moduleContent = @"
# $ModuleName.psm1
# $Description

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

# Export all public functions
Export-ModuleMember -Function *
"@
                $moduleFilePath = Join-Path $fullModulePath "$ModuleName.psm1"
                Set-Content -Path $moduleFilePath -Value $moduleContent -Encoding UTF8
                Write-Verbose "Created module file: $ModuleName.psm1"
            }

            # Create manifest if requested
            if ($CreateManifest) {
                Write-Verbose "Creating module manifest..."
                New-ModuleManifestFile -ModulePath $fullModulePath -ModuleName $ModuleName -Author $Author -Description $Description -Version $Version -Force:$Force
                Write-Verbose "Created module manifest: $ModuleName.psd1"
            }

            $result = [PSCustomObject]@{
                ModuleName = $ModuleName
                ModulePath = $fullModulePath
                Author = $Author
                Description = $Description
                Version = $Version
                CreatedDirectories = $directories
                CreatedFiles = @(
                    ".gitignore",
                    "README.md"
                )
                Success = $true
            }

            if ($CreateModuleFile) {
                $result.CreatedFiles += "$ModuleName.psm1"
            }
            if ($CreateManifest) {
                $result.CreatedFiles += "$ModuleName.psd1"
            }

            Write-Verbose "Module structure created successfully!"
            return $result
        }
    }
    catch {
        Write-Error "Failed to initialize module: $($_.Exception.Message)"
        throw
    }
}
