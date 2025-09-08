# Get-ModuleFiles.ps1
# Function to scan module directory and get all PowerShell files

function Get-ModuleFiles {
    <#
    .SYNOPSIS
        Scans a module directory and returns all PowerShell files organized by type.

    .DESCRIPTION
        This function recursively scans a module directory structure and categorizes PowerShell files
        into public functions, private functions, and other files. It looks for standard module
        structure with Public and Private folders.

    .PARAMETER ModulePath
        The path to the module directory to scan.

    .EXAMPLE
        Get-ModuleFiles -ModulePath "C:\MyModule"
        
        Scans the MyModule directory and returns categorized PowerShell files.

    .OUTPUTS
        PSCustomObject with the following properties:
        - PublicFunctions: Array of public function files
        - PrivateFunctions: Array of private function files
        - OtherFiles: Array of other PowerShell files
        - AllFiles: Array of all PowerShell files found
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateScript({Test-Path $_ -PathType Container})]
        [string]$ModulePath
    )

    try {
        Write-Verbose "Scanning module directory: $ModulePath"
        
        # Initialize result object
        $result = [PSCustomObject]@{
            PublicFunctions = @()
            PrivateFunctions = @()
            OtherFiles = @()
            AllFiles = @()
            ModulePath = $ModulePath
        }

        # Get all PowerShell files recursively
        $allPsFiles = Get-ChildItem -Path $ModulePath -Filter "*.ps1" -Recurse -File
        
        # Filter out files in .git, .vscode, and other common ignore directories
        $ignorePatterns = @('.git', '.vscode', '.vs', 'node_modules', '.nuget', 'packages')
        $filteredFiles = $allPsFiles | Where-Object {
            $filePath = $_.FullName
            $shouldInclude = $true
            
            foreach ($pattern in $ignorePatterns) {
                if ($filePath -like "*\$pattern\*") {
                    $shouldInclude = $false
                    break
                }
            }
            $shouldInclude
        }

        Write-Verbose "Found $($filteredFiles.Count) PowerShell files"

        foreach ($file in $filteredFiles) {
            $relativePath = $file.FullName.Substring($ModulePath.Length + 1)
            $fileInfo = [PSCustomObject]@{
                FullName = $file.FullName
                RelativePath = $relativePath
                Name = $file.Name
                Directory = $file.DirectoryName
                RelativeDirectory = Split-Path $relativePath -Parent
            }

            $result.AllFiles += $fileInfo

            # Categorize files based on directory structure
            if ($relativePath -like "Public\*" -or $relativePath -like "*\Public\*") {
                $result.PublicFunctions += $fileInfo
                Write-Verbose "Added public function: $relativePath"
            }
            elseif ($relativePath -like "Private\*" -or $relativePath -like "*\Private\*") {
                $result.PrivateFunctions += $fileInfo
                Write-Verbose "Added private function: $relativePath"
            }
            else {
                $result.OtherFiles += $fileInfo
                Write-Verbose "Added other file: $relativePath"
            }
        }

        Write-Verbose "Scan complete. Found $($result.PublicFunctions.Count) public functions, $($result.PrivateFunctions.Count) private functions, and $($result.OtherFiles.Count) other files."
        
        return $result
    }
    catch {
        Write-Error "Failed to scan module files: $($_.Exception.Message)"
        throw
    }
}
