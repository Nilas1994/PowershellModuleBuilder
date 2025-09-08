# Get-FileChecksum.ps1
# Calculates file checksums for integrity verification

function Get-FileChecksum {
    <#
    .SYNOPSIS
        Calculates a file's checksum for integrity verification.

    .DESCRIPTION
        This function calculates a SHA256 checksum of a file, which can be used to verify
        file integrity before and after operations like signing/unsigning.

    .PARAMETER FilePath
        Path to the file to calculate checksum for.

    .PARAMETER Algorithm
        The hash algorithm to use. Defaults to SHA256.

    .EXAMPLE
        Get-FileChecksum -FilePath "C:\Scripts\MyScript.ps1"
        
        Calculates the SHA256 checksum of MyScript.ps1.

    .EXAMPLE
        Get-FileChecksum -FilePath "C:\Scripts\MyScript.ps1" -Algorithm SHA1
        
        Calculates the SHA1 checksum of MyScript.ps1.

    .OUTPUTS
        System.String
        The calculated checksum as a hexadecimal string.

    .NOTES
        This function is used internally by the signing system to track file integrity.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateScript({Test-Path $_ -PathType Leaf})]
        [string]$FilePath,

        [Parameter(Mandatory = $false)]
        [ValidateSet('MD5', 'SHA1', 'SHA256', 'SHA384', 'SHA512')]
        [string]$Algorithm = 'SHA256'
    )

    try {
        $fileBytes = [System.IO.File]::ReadAllBytes($FilePath)
        $hasher = [System.Security.Cryptography.HashAlgorithm]::Create($Algorithm)
        $hashBytes = $hasher.ComputeHash($fileBytes)
        $hasher.Dispose()
        
        $checksum = [System.BitConverter]::ToString($hashBytes) -replace '-', ''
        
        Write-Verbose "Calculated $Algorithm checksum for $FilePath`: $checksum"
        return $checksum
    }
    catch {
        Write-Error "Failed to calculate checksum for file '$FilePath': $($_.Exception.Message)"
        throw
    }
}
