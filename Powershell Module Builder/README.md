# PowerShell Module Builder

A complete PowerShell module publishing solution for PowerShell 7+ that automates the creation, building, and publishing of PowerShell modules to local NuGet repositories.

## Features

- **Automatic Module Structure Scanning**: Discovers Public and Private function directories
- **Intelligent Manifest Generation**: Automatically creates module manifests with proper metadata
- **Local Repository Publishing**: Publishes modules to local NuGet repositories using official PowerShell functions
- **PowerShell 7+ Compatible**: Designed specifically for modern PowerShell versions
- **Step-by-Step Workflow**: Complete automation from module discovery to publication

## Quick Start

### 1. Use the Standalone Function (Recommended)

```powershell
# Load the function
. .\Publish-Module-Simple.ps1

# Publish a module
Publish-ModuleToLocalRepo -ModulePath ".\MyModule" -Author "Your Name" -Description "My awesome module" -RepositoryName "MyLocalRepo" -CreateManifest -Force
```

### 2. Use the Module Builder Module

```powershell
# Import the module
Import-Module .\ModuleBuilder.psm1 -Force

# Use the functions
Publish-ModuleComplete -ModulePath ".\MyModule" -Author "Your Name" -Description "My module" -CreateManifest -Force
```

## Usage Examples

### Basic Module Publishing

```powershell
# Simple publishing with automatic manifest creation
Publish-ModuleToLocalRepo -ModulePath ".\MyModule" -Author "John Doe" -Description "My awesome module" -CreateManifest -Force
```

### Custom Repository

```powershell
# Publish to a custom local repository
Publish-ModuleToLocalRepo -ModulePath ".\MyModule" -Author "John Doe" -Description "My module" -RepositoryName "MyCustomRepo" -RepositoryPath "C:\MyRepos\CustomRepo" -CreateManifest -Force
```

### Version Control

```powershell
# Publish with specific version
Publish-ModuleToLocalRepo -ModulePath ".\MyModule" -Author "John Doe" -Description "My module" -Version "2.1.0" -CreateManifest -Force
```

## Module Structure

The ModuleBuilder expects the following standard module structure:

```
MyModule/
├── MyModule.psm1          # Main module file
├── MyModule.psd1          # Module manifest (auto-generated)
├── Public/                # Public functions (exported)
│   ├── Get-Something.ps1
│   └── Set-Something.ps1
├── Private/               # Private functions (not exported)
│   ├── Helper-Function.ps1
│   └── Internal-Logic.ps1
└── README.md              # Module documentation
```

## Function Reference

### Publish-ModuleToLocalRepo

Main function for publishing modules to local repositories.

**Parameters:**
- `ModulePath` (Mandatory): Path to the module directory
- `ModuleName`: Name of the module (defaults to directory name)
- `Author`: Author of the module (default: "Unknown")
- `Description`: Description of the module (default: "PowerShell Module")
- `Version`: Version of the module (default: "1.0.0")
- `RepositoryName`: Name of the local repository (default: "LocalRepo")
- `RepositoryPath`: Path to the local repository (default: temp directory)
- `Force`: Force operations even if files exist
- `CreateManifest`: Create or update the module manifest

**Example:**
```powershell
Publish-ModuleToLocalRepo -ModulePath "C:\MyModule" -Author "John Doe" -Description "My awesome module" -RepositoryName "MyRepo" -CreateManifest -Force
```

## What It Does

1. **Scans Module Structure**: Automatically discovers Public and Private function directories
2. **Creates Module Manifest**: Generates a proper .psd1 file with metadata and function exports
3. **Sets Up Local Repository**: Creates and registers a local NuGet repository if needed
4. **Publishes Module**: Uses official PowerShell `Publish-Module` cmdlet
5. **Verifies Publication**: Confirms the module was published successfully

## Requirements

- PowerShell 7.0 or later
- PowerShellGet module (included with PowerShell 7+)
- NuGet provider (automatically installed)

## Installation

1. Download the `Publish-Module-Simple.ps1` file
2. Place it in your desired location
3. Load it with `. .\Publish-Module-Simple.ps1`
4. Start publishing modules!

## Troubleshooting

### Common Issues

1. **PowerShell Version**: Make sure you're using PowerShell 7+ with `pwsh` command
2. **Module Structure**: Ensure your module has Public/Private directories
3. **Manifest Issues**: Use `-CreateManifest` to auto-generate manifests
4. **Repository Issues**: The function automatically creates local repositories

### Debug Mode

Use `-Verbose` for detailed output:
```powershell
Publish-ModuleToLocalRepo -ModulePath ".\MyModule" -CreateManifest -Force -Verbose
```

## Example Workflow

```powershell
# 1. Create a module structure
mkdir MyAwesomeModule
mkdir MyAwesomeModule\Public
mkdir MyAwesomeModule\Private

# 2. Add some functions to Public\Get-Greeting.ps1
# (Add your function code here)

# 3. Create the main module file MyAwesomeModule\MyAwesomeModule.psm1
# (Add module loading code)

# 4. Publish the module
. .\Publish-Module-Simple.ps1
Publish-ModuleToLocalRepo -ModulePath ".\MyAwesomeModule" -Author "Your Name" -Description "My awesome module" -CreateManifest -Force

# 5. Install and use the module
Install-Module -Name "MyAwesomeModule" -Repository "LocalRepo" -Force
Import-Module MyAwesomeModule
Get-Greeting -Name "World"
```

## License

This project is provided as-is for educational and development purposes.

## Contributing

Feel free to modify and improve the functions to suit your needs!
