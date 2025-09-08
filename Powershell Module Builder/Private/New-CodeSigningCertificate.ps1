# New-CodeSigningCertificate.ps1
# Creates a self-signed code signing certificate for PowerShell modules

function New-CodeSigningCertificate {
    <#
    .SYNOPSIS
        Creates a self-signed code signing certificate for PowerShell modules.

    .DESCRIPTION
        This function creates a self-signed X.509 certificate specifically designed for code signing.
        The certificate is created in the current user's certificate store and can be used to sign
        PowerShell scripts and modules.

    .PARAMETER SubjectName
        The subject name for the certificate. Defaults to "PowerShell Code Signing Certificate".

    .PARAMETER ValidityPeriod
        The validity period in days. Defaults to 365 days (1 year).

    .PARAMETER KeyLength
        The RSA key length in bits. Defaults to 2048 bits.

    .PARAMETER StoreLocation
        The certificate store location. Defaults to CurrentUser.

    .PARAMETER StoreName
        The certificate store name. Defaults to My (Personal).

    .PARAMETER FriendlyName
        A friendly name for the certificate. If not specified, uses the SubjectName.

    .PARAMETER ExportPath
        Optional path to export the certificate as a .pfx file for backup purposes.

    .PARAMETER Password
        Password for the exported .pfx file. If not specified, a random password is generated.

    .EXAMPLE
        New-CodeSigningCertificate
        
        Creates a basic code signing certificate with default settings.

    .EXAMPLE
        New-CodeSigningCertificate -SubjectName "My Company Code Signing" -ValidityPeriod 730 -ExportPath "C:\Certs\MyCodeSigning.pfx"
        
        Creates a certificate with custom subject name, 2-year validity, and exports it to a file.

    .OUTPUTS
        System.Security.Cryptography.X509Certificates.X509Certificate2
        The created certificate object.

    .NOTES
        This function requires administrative privileges to create certificates in the local machine store.
        For current user store, no admin privileges are required.
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param(
        [Parameter(Mandatory = $false)]
        [string]$SubjectName = "PowerShell Code Signing Certificate",

        [Parameter(Mandatory = $false)]
        [int]$ValidityPeriod = 365,

        [Parameter(Mandatory = $false)]
        [ValidateSet(1024, 2048, 4096)]
        [int]$KeyLength = 2048,

        [Parameter(Mandatory = $false)]
        [System.Security.Cryptography.X509Certificates.StoreLocation]$StoreLocation = [System.Security.Cryptography.X509Certificates.StoreLocation]::CurrentUser,

        [Parameter(Mandatory = $false)]
        [string]$StoreName = "My",

        [Parameter(Mandatory = $false)]
        [string]$FriendlyName,

        [Parameter(Mandatory = $false)]
        [string]$ExportPath,

        [Parameter(Mandatory = $false)]
        [SecureString]$Password
    )

    try {
        Write-Host "Creating code signing certificate..." -ForegroundColor Yellow

        # Set friendly name if not provided
        if (-not $FriendlyName) {
            $FriendlyName = $SubjectName
        }

        # Generate a random password if not provided and export path is specified
        if ($ExportPath -and -not $Password) {
            $Password = ConvertTo-SecureString -String (New-Guid).ToString().Replace('-', '') -AsPlainText -Force
            Write-Host "Generated random password for certificate export" -ForegroundColor Cyan
        }

        # Create the certificate request
        $certRequest = New-Object System.Security.Cryptography.X509Certificates.CertificateRequest(
            "CN=$SubjectName",
            [System.Security.Cryptography.RSA]::Create($KeyLength),
            [System.Security.Cryptography.HashAlgorithmName]::SHA256
        )

        # Add code signing EKU (Enhanced Key Usage)
        $certRequest.CertificateExtensions.Add(
            [System.Security.Cryptography.X509Certificates.X509KeyUsageExtension]::new(
                [System.Security.Cryptography.X509Certificates.X509KeyUsageFlags]::DigitalSignature,
                $false
            )
        )

        # Add code signing application policy
        $codeSigningOid = [System.Security.Cryptography.Oid]::new("Code Signing", "1.3.6.1.5.5.7.3.3")
        $certRequest.CertificateExtensions.Add(
            [System.Security.Cryptography.X509Certificates.X509EnhancedKeyUsageExtension]::new(
                [System.Security.Cryptography.OidCollection]::new($codeSigningOid),
                $false
            )
        )

        # Set validity period
        $notBefore = Get-Date
        $notAfter = $notBefore.AddDays($ValidityPeriod)

        # Create self-signed certificate
        $certificate = $certRequest.CreateSelfSigned($notBefore, $notAfter)

        # Set friendly name
        $certificate.FriendlyName = $FriendlyName

        # Add to certificate store
        $store = [System.Security.Cryptography.X509Certificates.X509Store]::new($StoreName, $StoreLocation)
        $store.Open([System.Security.Cryptography.X509Certificates.OpenFlags]::ReadWrite)

        if ($PSCmdlet.ShouldProcess($SubjectName, "Add certificate to $StoreLocation\$StoreName store")) {
            $store.Add($certificate)
            Write-Host "✓ Certificate added to $StoreLocation\$StoreName store" -ForegroundColor Green
        }

        $store.Close()

        # Export certificate if path is provided
        if ($ExportPath) {
            if ($PSCmdlet.ShouldProcess($ExportPath, "Export certificate to file")) {
                $certBytes = $certificate.Export([System.Security.Cryptography.X509Certificates.X509ContentType]::Pfx, $Password)
                [System.IO.File]::WriteAllBytes($ExportPath, $certBytes)
                Write-Host "✓ Certificate exported to: $ExportPath" -ForegroundColor Green
                
                if ($Password) {
                    $plainPassword = [System.Runtime.InteropServices.Marshal]::PtrToStringAuto([System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($Password))
                    Write-Host "Certificate password: $plainPassword" -ForegroundColor Cyan
                    Write-Host "Save this password securely!" -ForegroundColor Yellow
                }
            }
        }

        Write-Host "✓ Code signing certificate created successfully" -ForegroundColor Green
        Write-Host "  Subject: $($certificate.Subject)" -ForegroundColor White
        Write-Host "  Thumbprint: $($certificate.Thumbprint)" -ForegroundColor White
        Write-Host "  Valid from: $($certificate.NotBefore)" -ForegroundColor White
        Write-Host "  Valid to: $($certificate.NotAfter)" -ForegroundColor White
        Write-Host "  Store: $StoreLocation\$StoreName" -ForegroundColor White

        return $certificate
    }
    catch {
        Write-Error "Failed to create code signing certificate: $($_.Exception.Message)"
        throw
    }
}
