# Test-InputValidation.ps1
# Private function for input validation

function Test-InputValidation {
    <#
    .SYNOPSIS
        Validates input parameters.

    .DESCRIPTION
        This private function provides common input validation functionality
        for the module. It's not exported and is only available within the module.

    .PARAMETER Input
        The input to validate.

    .PARAMETER Type
        The expected type of the input.

    .OUTPUTS
        Boolean indicating if the input is valid.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [object]$Input,

        [Parameter(Mandatory = $true)]
        [ValidateSet("String", "Number", "Email", "Path")]
        [string]$Type
    )

    switch ($Type) {
        "String" {
            return ($Input -is [string] -and $Input.Trim().Length -gt 0)
        }
        "Number" {
            return ($Input -match '^\d+$')
        }
        "Email" {
            return ($Input -match '^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$')
        }
        "Path" {
            return (Test-Path $Input -ErrorAction SilentlyContinue)
        }
        default {
            return $false
        }
    }
}

