# ModuleBuilder.psm1
# PowerShell Module Builder - Complete Publishing Solution

#Requires -Version 7.0

# Get the module's root directory
$ModuleRoot = $PSScriptRoot

# Import all function files
Get-ChildItem -Path "$ModuleRoot\Public" -Filter "*.ps1" -Recurse -ErrorAction SilentlyContinue | ForEach-Object {
    . $_.FullName
}

Get-ChildItem -Path "$ModuleRoot\Private" -Filter "*.ps1" -Recurse -ErrorAction SilentlyContinue | ForEach-Object {
    . $_.FullName
}

# Export all functions
Export-ModuleMember -Function *