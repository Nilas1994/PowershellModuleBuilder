# Test-FileIntegrity.ps1
# Tests file integrity using checksum headers

function Test-FileIntegrity {
    <#
    .SYNOPSIS
        Tests file integrity using checksum headers.

    .DESCRIPTION
        This function verifies file integrity by comparing the current file checksum
        with the checksum stored in the file's header. This is useful for detecting
        file corruption or unauthorized modifications.

    .PARAMETER FilePath
        Path to the file to test.

    .PARAMETER Algorithm
        The hash algorithm to use for verification. If not specified, uses the algorithm from the header.

    .EXAMPLE
        Test-FileIntegrity -FilePath "C:\Scripts\MyScript.ps1"
        
        Tests the integrity of MyScript.ps1 using the checksum header.

    .EXAMPLE
        Test-FileIntegrity -FilePath "C:\Scripts\MyScript.ps1" -Algorithm SHA256
        
        Tests the integrity of MyScript.ps1 using SHA256, regardless of the header algorithm.

    .OUTPUTS
        System.Management.Automation.PSCustomObject
        An object containing the integrity test results.

    .NOTES
        This function is used internally by the signing system to verify file integrity.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory = $true)]
        [ValidateScript({Test-Path $_ -PathType Leaf})]
        [string]$FilePath,

        [Parameter(Mandatory = $false)]
        [ValidateSet('MD5', 'SHA1', 'SHA256', 'SHA384', 'SHA512')]
        [string]$Algorithm
    )

    $result = [PSCustomObject]@{
        FilePath = $FilePath
        HasHeader = $false
        IntegrityValid = $false
        OriginalChecksum = $null
        CurrentChecksum = $null
        Algorithm = $null
        Error = $null
        Timestamp = Get-Date
    }

    try {
        Write-Host "Testing file integrity: $FilePath" -ForegroundColor Yellow

        # Read file content
        $content = Get-Content $FilePath -Raw -Encoding UTF8

        # Check if file has a checksum header
        if ($content -notmatch '# ORIGINAL_CHECKSUM:') {
            Write-Warning "File does not have a checksum header. Cannot verify integrity."
            $result.Error = "No checksum header found"
            return $result
        }

        $result.HasHeader = $true

        # Extract checksum and algorithm from header
        $originalChecksum = $null
        $headerAlgorithm = 'SHA256'
        
        if ($content -match '# ORIGINAL_CHECKSUM: ([A-F0-9]+)') {
            $originalChecksum = $matches[1]
        }
        
        if ($content -match '# ORIGINAL_ALGORITHM: ([A-Z0-9]+)') {
            $headerAlgorithm = $matches[1]
        }

        $result.OriginalChecksum = $originalChecksum

        # Use specified algorithm or header algorithm
        $testAlgorithm = if ($Algorithm) { $Algorithm } else { $headerAlgorithm }
        $result.Algorithm = $testAlgorithm

        # Calculate current checksum
        $currentChecksum = Get-FileChecksum -FilePath $FilePath -Algorithm $testAlgorithm
        $result.CurrentChecksum = $currentChecksum

        # Compare checksums
        if ($currentChecksum -eq $originalChecksum) {
            $result.IntegrityValid = $true
            Write-Host "  ✓ File integrity verified" -ForegroundColor Green
            Write-Host "    Algorithm: $testAlgorithm" -ForegroundColor White
            Write-Host "    Checksum: $currentChecksum" -ForegroundColor White
        } else {
            Write-Host "  ✗ File integrity check failed" -ForegroundColor Red
            Write-Host "    Original checksum: $originalChecksum" -ForegroundColor White
            Write-Host "    Current checksum: $currentChecksum" -ForegroundColor White
            Write-Host "    Algorithm: $testAlgorithm" -ForegroundColor White
        }

        return $result
    }
    catch {
        Write-Error "Failed to test file integrity: $($_.Exception.Message)"
        $result.Error = $_.Exception.Message
        return $result
    }
}
