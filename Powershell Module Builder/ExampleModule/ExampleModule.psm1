# ExampleModule.psm1
# Example PowerShell Module

#Requires -Version 5.1

# Export all functions
Export-ModuleMember -Function *

# Get the module's root directory
$ModuleRoot = $PSScriptRoot

# Import private functions
Get-ChildItem -Path "$ModuleRoot\Private" -Filter "*.ps1" -Recurse | ForEach-Object {
    . $_.FullName
}

# Import public functions
Get-ChildItem -Path "$ModuleRoot\Public" -Filter "*.ps1" -Recurse | ForEach-Object {
    . $_.FullName
}
