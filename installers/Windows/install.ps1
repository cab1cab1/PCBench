
#requires -Version 5.1

$ErrorActionPreference = "Continue"

Write-Host ""
Write-Host "======================================"
Write-Host "       PCBench Development Setup"
Write-Host "======================================"
Write-Host ""

# --------------------------------------------------
# 1. Platform checks
# --------------------------------------------------

if ($env:OS -ne "Windows_NT") {
    Write-Error "This installer is intended for Windows."
    exit 1
}

$Architecture = [System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture

Write-Host "[INFO] Windows detected"
Write-Host "[INFO] Architecture: $Architecture"

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Error "WinGet was not found. Install or update App Installer, then run this script again."
    exit 1
}

# --------------------------------------------------
# 2. Refresh PATH after installations
# --------------------------------------------------

function Update-SessionPath {
    $MachinePath = [Environment]::GetEnvironmentVariable("Path", "Machine")
    $UserPath = [Environment]::GetEnvironmentVariable("Path", "User")

    $env:Path = "$MachinePath;$UserPath"
}

# --------------------------------------------------
# 3. WinGet installation helper
# --------------------------------------------------

$InstallResults = @()

function Install-WingetPackage {
    param(
        [string]$Name,
        [string]$PackageId
    )

    Write-Host ""
    Write-Host "[INSTALL] $Name ($PackageId)"

    & winget install `
        --id $PackageId `
        --exact `
        --silent `
        --accept-package-agreements `
        --accept-source-agreements `
        --disable-interactivity

    $ExitCode = $LASTEXITCODE

    if ($ExitCode -eq 0) {
        Write-Host "[OK] $Name"
        $script:InstallResults += "[OK] $Name"
    }
    else {
        Write-Warning "Installation failed or needs attention: $Name (exit code $ExitCode)"
        $script:InstallResults += "[FAILED] $Name"
    }
}

# --------------------------------------------------
# 4. Core development packages
# --------------------------------------------------

Write-Host ""
Write-Host "[1/5] Installing core development tools..."

$Packages = @(
    @{ Name = "Git";             Id = "Git.Git" }
    @{ Name = "Git LFS";         Id = "GitHub.GitLFS" }
    @{ Name = "Python 3.13";     Id = "Python.Python.3.13" }
    @{ Name = "CMake";           Id = "Kitware.CMake" }
    @{ Name = "Ninja";           Id = "Ninja-build.Ninja" }
    @{ Name = "LLVM / Clang";    Id = "LLVM.LLVM" }
    @{ Name = "Go";              Id = "GoLang.Go" }
    @{ Name = "Rustup";          Id = "Rustlang.Rustup" }
    @{ Name = ".NET 10 SDK";     Id = "Microsoft.DotNet.SDK.10" }
    @{ Name = "Java JDK 21";    Id = "EclipseAdoptium.Temurin.21.JDK" }
    @{ Name = "Ruby";            Id = "RubyInstallerTeam.RubyWithDevKit.3.4" }
    @{ Name = "Strawberry Perl"; Id = "StrawberryPerl.StrawberryPerl" }
    @{ Name = "R";               Id = "RProject.R" }
    @{ Name = "Julia";           Id = "Julialang.Julia" }
    @{ Name = "Racket";          Id = "Racket.Racket" }
    @{ Name = "SWI-Prolog";      Id = "SWI-Prolog.SWI-Prolog" }
    @{ Name = "MSYS2";           Id = "MSYS2.MSYS2" }
    @{ Name = "7-Zip";           Id = "7zip.7zip" }
)

foreach ($Package in $Packages) {
    Install-WingetPackage -Name $Package.Name -PackageId $Package.Id
}

# --------------------------------------------------
# 5. Configure Rust
# --------------------------------------------------

Write-Host ""
Write-Host "[2/5] Configuring Rust..."

Update-SessionPath

if (Get-Command rustup -ErrorAction SilentlyContinue) {
    rustup toolchain install stable
    rustup default stable
    rustup component add rustfmt clippy

    Write-Host "[OK] Rust configured"
}
else {
    Write-Warning "Rustup was not found. Open a new terminal and retry."
}

# --------------------------------------------------
# 6. Python environment
# --------------------------------------------------

Write-Host ""
Write-Host "[3/5] Configuring Python..."

Update-SessionPath

$Python = Get-Command python -ErrorAction SilentlyContinue

if ($Python) {
    $ProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot "..\..")).Path
    $Requirements = Join-Path $ProjectRoot "requirements.txt"
    $VirtualEnvironment = Join-Path $ProjectRoot ".venv"

    if (-not (Test-Path $VirtualEnvironment)) {
        python -m venv $VirtualEnvironment
    }

    $VenvPython = Join-Path $VirtualEnvironment "Scripts\python.exe"

    if (Test-Path $VenvPython) {
        & $VenvPython -m pip install --upgrade pip

        if (Test-Path $Requirements) {
            & $VenvPython -m pip install -r $Requirements
            Write-Host "[OK] Python dependencies installed"
        }
        else {
            Write-Warning "requirements.txt was not found. Skipping Python dependencies."
        }
    }
}
else {
    Write-Warning "Python was not found. Open a new terminal and retry."
}

# --------------------------------------------------
# 7. Verify installed toolchains
# --------------------------------------------------

Write-Host ""
Write-Host "[4/5] Verifying toolchains..."

Update-SessionPath

function Test-Tool {
    param(
        [string]$Name,
        [string]$Command,
        [string[]]$Arguments = @("--version")
    )

    $Executable = Get-Command $Command -ErrorAction SilentlyContinue

    if ($Executable) {
        try {
            $Version = & $Executable.Source @Arguments 2>&1 |
                Select-Object -First 1

            Write-Host "[FOUND] $Name - $Version"
        }
        catch {
            Write-Warning "[FOUND] $Name, but version check failed."
        }
    }
    else {
        Write-Host "[MISSING] $Name"
    }
}

$Tools = @(
    @{ Name = "Git";          Command = "git";      Args = @("--version") }
    @{ Name = "Python";       Command = "python";   Args = @("--version") }
    @{ Name = "C compiler";   Command = "clang";   Args = @("--version") }
    @{ Name = "C++ compiler"; Command = "clang++"; Args = @("--version") }
    @{ Name = "CMake";        Command = "cmake";    Args = @("--version") }
    @{ Name = "Ninja";        Command = "ninja";    Args = @("--version") }
    @{ Name = "Rust";         Command = "rustc";    Args = @("--version") }
    @{ Name = "Cargo";        Command = "cargo";    Args = @("--version") }
    @{ Name = "Go";           Command = "go";       Args = @("version") }
    @{ Name = ".NET";         Command = "dotnet";   Args = @("--version") }
    @{ Name = "Java";         Command = "java";     Args = @("--version") }
    @{ Name = "Ruby";         Command = "ruby";     Args = @("--version") }
    @{ Name = "Perl";         Command = "perl";     Args = @("-v") }
    @{ Name = "R";            Command = "Rscript";  Args = @("--version") }
    @{ Name = "Julia";        Command = "julia";    Args = @("--version") }
    @{ Name = "Racket";       Command = "racket";   Args = @("--version") }
    @{ Name = "Prolog";       Command = "swipl";    Args = @("--version") }
    @{ Name = "PowerShell";   Command = "pwsh";     Args = @("--version") }
)

foreach ($Tool in $Tools) {
    Test-Tool -Name $Tool.Name -Command $Tool.Command -Arguments $Tool.Args
}

# --------------------------------------------------
# 8. Languages requiring additional setup
# --------------------------------------------------

Write-Host ""
Write-Host "[5/5] Additional toolchain notes..."

$ManualSetup = @(
    "BASIC / FreeBASIC",
    "Clojure",
    "D",
    "Dart",
    "Delphi",
    "Elixir",
    "F# and Visual Basic (provided by the .NET SDK; verify workloads as needed)",
    "Fortran",
    "FoxPro",
    "Haskell",
    "Kotlin",
    "Ladder Logic",
    "Lisp / Common Lisp",
    "MATLAB",
    "ML / Standard ML",
    "Objective-C runtime support",
    "OCaml",
    "Pascal (Free Pascal)",
    "PL/I",
    "COBOL",
    "Swift",
    "VBScript",
    "Xojo",
    "Zig"
)

Write-Host ""
Write-Host "These languages need separate installation or configuration:"
foreach ($Language in $ManualSetup) {
    Write-Host "  [MANUAL] $Language"
}

# --------------------------------------------------
# 9. Finish
# --------------------------------------------------

Write-Host ""
Write-Host "======================================"
Write-Host " PCBench setup process finished!"
Write-Host "======================================"
Write-Host ""
Write-Host "Installation results:"
$InstallResults | ForEach-Object { Write-Host "  $_" }

Write-Host ""
Write-Host "IMPORTANT:"
Write-Host "  - Restart your terminal to refresh PATH."
Write-Host "  - Review any failed or missing toolchains."
Write-Host "  - Some languages require separate setup."
Write-Host "  - This script does not install PCBench itself."
Write-Host ""
