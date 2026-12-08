package main

import "core:fmt"

// ============================================================
// PCBENCH — ADAPTER MANAGEMENT SYSTEM
// 47 LANGUAGE ADAPTERS + CROSS-PLATFORM DEPENDENCY DATABASE
// ============================================================

// ------------------------------------------------------------
// STATES AND TYPES
// ------------------------------------------------------------

Adapter_Status :: enum {
    UNREGISTERED,
    REGISTERED,
    AVAILABLE,
    UNAVAILABLE,
    EXECUTING,
    FAILED,
}

Adapter_Health :: enum {
    UNKNOWN,
    HEALTHY,
    WARNING,
    BROKEN,
}

Adapter_Kind :: enum {
    INTERPRETED,
    COMPILED,
    HYBRID,
    DATABASE,
    AUTOMATION,
    UNKNOWN,
}

Operating_System :: enum {
    LINUX,
    WINDOWS,
    MACOS,
    FREEBSD,
    OPENBSD,
    NETBSD,
    DRAGONFLY_BSD,
    OTHER,
}

Package_Manager :: enum {
    APT,
    DNF,
    PACMAN,
    ZYPPER,
    APK,
    PORTAGE,
    XBPS,
    NIX,

    WINGET,
    CHOCOLATEY,
    SCOOP,
    MSYS2,

    HOMEBREW,
    MACPORTS,

    FREEBSD_PKG,
    FREEBSD_PORTS,
    OPENBSD_PKG_ADD,
    NETBSD_PKGIN,
    NETBSD_PKG_SRC,
    DRAGONFLY_PKG,
    DRAGONFLY_DPORTS,

    MANUAL,
}

Dependency_Support :: enum {
    PACKAGE_LIST_PRESENT,
    MANUAL_REQUIRED,
    UNSUPPORTED,
    UNVERIFIED,
}

// ------------------------------------------------------------
// ADAPTER DATA
// ------------------------------------------------------------

Benchmark_Adapter :: struct {
    adapter_id: string,
    adapter_name: string,

    language: string,
    language_version: string,
    kind: Adapter_Kind,

    component: string,

    executable: string,
    compiler_path: string,
    compiler_version: string,
    runtime_path: string,
    runtime_version: string,

    required_tool: string,
    required_dependencies: string,
    minimum_version: string,

    linux_packages: string,
    windows_packages: string,
    dependency_notes: string,

    compile_required: bool,
    timeout_seconds: u32,
    enabled: bool,

    status: Adapter_Status,
    health: Adapter_Health,
    availability_reason: string,
    last_error: string,

    executions: u64,
    successful_executions: u64,
    failed_executions: u64,
}

Adapter_Registry :: struct {
    adapters: [dynamic]Benchmark_Adapter,
    initialized: bool,

    total_registered: u64,
    total_available: u64,
    total_unavailable: u64,
}

Adapter_Dependency_Info :: struct {
    adapter_id: string,
    primary_tool: string,
    linux_packages: string,
    windows_packages: string,
    notes: string,
}

// ------------------------------------------------------------
// PLATFORM DATA
// ------------------------------------------------------------

Platform_Profile :: struct {
    profile_id: string,
    family: string,
    operating_system: Operating_System,
    package_manager: Package_Manager,
    install_command: string,
    notes: string,
}

Adapter_Dependency_Recommendation :: struct {
    adapter_id: string,
    profile_id: string,
    package_manager: Package_Manager,
    support: Dependency_Support,
    packages: string,
    install_command: string,
    notes: string,
}

// Compact adapter registration definition.
Adapter_Definition :: struct {
    adapter_id: string,
    adapter_name: string,
    language: string,
    executable: string,
    kind: Adapter_Kind,
    component: string,
    compile_required: bool,
}

// ------------------------------------------------------------
// HELPERS
// ------------------------------------------------------------

adapter_string_empty :: proc(value: string) -> bool {
    return len(value) == 0
}

// ------------------------------------------------------------
// INITIALIZATION
// ------------------------------------------------------------

adapter_registry_init :: proc(registry: ^Adapter_Registry) {
    registry.adapters = make([dynamic]Benchmark_Adapter)
    registry.initialized = true

    registry.total_registered = 0
    registry.total_available = 0
    registry.total_unavailable = 0

    log_info("ADAPTER", "Adapter registry initialized")
}

adapter_registry_destroy :: proc(registry: ^Adapter_Registry) {
    delete(registry.adapters)

    registry.initialized = false

    registry.total_registered = 0
    registry.total_available = 0
    registry.total_unavailable = 0

    log_info("ADAPTER", "Adapter registry destroyed")
}

// ------------------------------------------------------------
// ADAPTER CONSTRUCTION
// ------------------------------------------------------------

adapter_create :: proc(
    adapter_id: string,
    adapter_name: string,
    language: string,
    executable: string,
    kind: Adapter_Kind,
    component: string,
    compile_required: bool,
) -> Benchmark_Adapter {
    return Benchmark_Adapter {
        adapter_id = adapter_id,
        adapter_name = adapter_name,

        language = language,
        language_version = "Unknown",
        kind = kind,

        component = component,

        executable = executable,
        compiler_path = "",
        compiler_version = "Unknown",
        runtime_path = "",
        runtime_version = "Unknown",

        required_tool = executable,
        required_dependencies = "",
        minimum_version = "",

        linux_packages = "",
        windows_packages = "",
        dependency_notes = "",

        compile_required = compile_required,
        timeout_seconds = 300,
        enabled = true,

        status = .REGISTERED,
        health = .UNKNOWN,
        availability_reason = "Toolchain has not been checked",
        last_error = "",

        executions = 0,
        successful_executions = 0,
        failed_executions = 0,
    }
}

// ------------------------------------------------------------
// REGISTRATION
// ------------------------------------------------------------

adapter_register :: proc(
    registry: ^Adapter_Registry,
    adapter: Benchmark_Adapter,
) -> bool {
    if !registry.initialized {
        log_error("ADAPTER", "Registry is not initialized")
        return false
    }

    if adapter_string_empty(adapter.adapter_id) {
        log_error("ADAPTER", "Adapter ID cannot be empty")
        return false
    }

    if adapter_string_empty(adapter.language) {
        log_error("ADAPTER", "Adapter language cannot be empty")
        return false
    }

    for existing in registry.adapters {
        if existing.adapter_id == adapter.adapter_id {
            log_warning("ADAPTER", "Duplicate adapter registration")
            return false
        }
    }

    append(&registry.adapters, adapter)
    registry.total_registered += 1

    return true
}

// ------------------------------------------------------------
// STANDARD LANGUAGE SET — ALL 47
// ------------------------------------------------------------

ADAPTER_DEFINITIONS :: [47]Adapter_Definition {
    {"python", "Python Adapter", "Python", "python3", .INTERPRETED, "CPU", false},
    {"c", "C Adapter", "C", "gcc", .COMPILED, "CPU", true},
    {"cpp", "C++ Adapter", "C++", "g++", .COMPILED, "CPU", true},
    {"rust", "Rust Adapter", "Rust", "rustc", .COMPILED, "CPU", true},
    {"zig", "Zig Adapter", "Zig", "zig", .COMPILED, "CPU", true},
    {"d", "D Adapter", "D", "ldc2", .COMPILED, "CPU", true},
    {"fortran", "Fortran Adapter", "Fortran", "gfortran", .COMPILED, "CPU", true},
    {"objc", "Objective-C Adapter", "Objective-C", "clang", .COMPILED, "CPU", true},
    {"delphi", "Delphi Adapter", "Delphi", "fpc", .COMPILED, "CPU", true},
    {"pascal", "Pascal Adapter", "Pascal", "fpc", .COMPILED, "CPU", true},
    {"go", "Go Adapter", "Go", "go", .COMPILED, "CPU", true},
    {"swift", "Swift Adapter", "Swift", "swift", .COMPILED, "CPU", true},
    {"cobol", "COBOL Adapter", "COBOL", "cobc", .COMPILED, "CPU", true},
    {"csharp", "C# Adapter", "C#", "dotnet", .COMPILED, "CPU", true},
    {"fsharp", "F# Adapter", "F#", "dotnet", .COMPILED, "CPU", true},
    {"vbnet", "Visual Basic Adapter", "Visual Basic", "dotnet", .COMPILED, "CPU", true},
    {"java", "Java Adapter", "Java", "java", .HYBRID, "CPU", true},
    {"kotlin", "Kotlin Adapter", "Kotlin", "kotlinc", .COMPILED, "CPU", true},
    {"clojure", "Clojure Adapter", "Clojure", "clojure", .INTERPRETED, "CPU", false},
    {"dart", "Dart Adapter", "Dart", "dart", .HYBRID, "CPU", true},
    {"ruby", "Ruby Adapter", "Ruby", "ruby", .INTERPRETED, "CPU", false},
    {"xojo", "Xojo Adapter", "Xojo", "xojo", .COMPILED, "CPU", true},
    {"basic", "BASIC Adapter", "BASIC", "fbc", .COMPILED, "CPU", true},
    {"vbscript", "VBScript Adapter", "VBScript", "cscript", .INTERPRETED, "CPU", false},
    {"lua", "Lua Adapter", "Lua", "lua", .INTERPRETED, "CPU", false},
    {"shell", "ShellScript Adapter", "ShellScript", "bash", .INTERPRETED, "CPU", false},
    {"racket", "Racket Adapter", "Racket", "racket", .INTERPRETED, "CPU", false},
    {"lisp", "Lisp Adapter", "Common Lisp", "sbcl", .INTERPRETED, "CPU", false},
    {"ocaml", "OCaml Adapter", "OCaml", "ocaml", .COMPILED, "CPU", true},
    {"ml", "Standard ML Adapter", "ML", "sml", .INTERPRETED, "CPU", false},
    {"julia", "Julia Adapter", "Julia", "julia", .INTERPRETED, "CPU", false},
    {"haskell", "Haskell Adapter", "Haskell", "ghc", .COMPILED, "CPU", true},
    {"elixir", "Elixir Adapter", "Elixir", "elixir", .INTERPRETED, "CPU", false},
    {"r", "R Adapter", "R", "Rscript", .INTERPRETED, "CPU", false},
    {"matlab", "MATLAB Adapter", "MATLAB", "matlab", .INTERPRETED, "CPU", false},
    {"perl", "Perl Adapter", "Perl", "perl", .INTERPRETED, "CPU", false},
    {"sql", "SQL Adapter", "SQL", "sqlite3", .DATABASE, "STORAGE", false},
    {"foxpro", "FoxPro Adapter", "FoxPro", "foxpro", .INTERPRETED, "CPU", false},
    {"pli", "PL/I Adapter", "PL/I", "pli", .COMPILED, "CPU", true},
    {"ladder", "Ladder Logic Adapter", "Ladder Logic", "beremiz", .AUTOMATION, "CPU", false},
    {"prolog", "Prolog Adapter", "Prolog", "swipl", .INTERPRETED, "CPU", false},
    {"ada", "Ada Adapter", "Ada", "gnatmake", .COMPILED, "CPU", true},
    {"nim", "Nim Adapter", "Nim", "nim", .COMPILED, "CPU", true},
    {"crystal", "Crystal Adapter", "Crystal", "crystal", .COMPILED, "CPU", true},
    {"smalltalk", "Smalltalk Adapter", "Smalltalk", "gst", .INTERPRETED, "CPU", false},
    {"oberon", "Oberon Adapter", "Oberon", "oberonc", .COMPILED, "CPU", true},
    {"forth", "Forth Adapter", "Forth", "gforth", .INTERPRETED, "CPU", false},
}

adapter_register_standard_set :: proc(
    registry: ^Adapter_Registry,
) -> bool {
    if !registry.initialized {
        return false
    }

    success := true

    for definition in ADAPTER_DEFINITIONS {
        adapter := adapter_create(
            definition.adapter_id,
            definition.adapter_name,
            definition.language,
            definition.executable,
            definition.kind,
            definition.component,
            definition.compile_required,
        )

        success = adapter_register(registry, adapter) && success
    }

    if !success {
        log_error("ADAPTER", "One or more adapters could not be registered")
        return false
    }

    adapter_configure_local_profile(registry)

    log_info("ADAPTER", "All 47 language adapters registered")
    return true
}

// ------------------------------------------------------------
// DEFAULT TOOLCHAIN PROFILE
// ------------------------------------------------------------

// Uses executable names resolved through PATH.
// Platform-specific detection should set actual executable paths.

adapter_configure_local_profile :: proc(
    registry: ^Adapter_Registry,
) {
    adapter_set_toolchain(registry, "python", "python3", "", false)
    adapter_set_toolchain(registry, "c", "gcc", "gcc", true)
    adapter_set_toolchain(registry, "cpp", "g++", "g++", true)
    adapter_set_toolchain(registry, "rust", "rustc", "rustc", true)
}

// ------------------------------------------------------------
// LOOKUP
// ------------------------------------------------------------

adapter_find :: proc(
    registry: ^Adapter_Registry,
    adapter_id: string,
) -> ^Benchmark_Adapter {
    if !registry.initialized {
        return nil
    }

    for i in 0..<len(registry.adapters) {
        if registry.adapters[i].adapter_id == adapter_id {
            return &registry.adapters[i]
        }
    }

    return nil
}

adapter_find_language :: proc(
    registry: ^Adapter_Registry,
    language: string,
) -> ^Benchmark_Adapter {
    if !registry.initialized {
        return nil
    }

    for i in 0..<len(registry.adapters) {
        if registry.adapters[i].language == language {
            return &registry.adapters[i]
        }
    }

    return nil
}

// ------------------------------------------------------------
// TOOLCHAIN CONFIGURATION
// ------------------------------------------------------------

adapter_set_toolchain :: proc(
    registry: ^Adapter_Registry,
    adapter_id: string,
    executable: string,
    compiler_path: string,
    compile_required: bool,
) -> bool {
    adapter := adapter_find(registry, adapter_id)

    if adapter == nil {
        return false
    }

    adapter.executable = executable
    adapter.compiler_path = compiler_path
    adapter.compile_required = compile_required

    return true
}

adapter_set_version :: proc(
    registry: ^Adapter_Registry,
    adapter_id: string,
    language_version: string,
    compiler_version: string,
) -> bool {
    adapter := adapter_find(registry, adapter_id)

    if adapter == nil {
        return false
    }

    adapter.language_version = language_version
    adapter.compiler_version = compiler_version

    return true
}

// ------------------------------------------------------------
// AVAILABILITY
// ------------------------------------------------------------

adapter_set_available :: proc(
    registry: ^Adapter_Registry,
    adapter_id: string,
    available: bool,
) -> bool {
    adapter := adapter_find(registry, adapter_id)

    if adapter == nil {
        return false
    }

    if available {
        adapter.status = .AVAILABLE
        adapter.health = .HEALTHY
        adapter.availability_reason = "Toolchain available"
    } else {
        adapter.status = .UNAVAILABLE
        adapter.health = .WARNING
        adapter.availability_reason = "Required toolchain unavailable"
    }

    return true
}

adapter_set_unavailable_reason :: proc(
    registry: ^Adapter_Registry,
    adapter_id: string,
    reason: string,
) -> bool {
    adapter := adapter_find(registry, adapter_id)

    if adapter == nil {
        return false
    }

    adapter.status = .UNAVAILABLE
    adapter.health = .WARNING
    adapter.availability_reason = reason

    return true
}

adapter_is_runnable :: proc(
    adapter: ^Benchmark_Adapter,
) -> bool {
    if adapter == nil {
        return false
    }

    return adapter.enabled && adapter.status == .AVAILABLE
}

// ------------------------------------------------------------
// ENABLE / DISABLE
// ------------------------------------------------------------

adapter_set_enabled :: proc(
    registry: ^Adapter_Registry,
    adapter_id: string,
    enabled: bool,
) -> bool {
    adapter := adapter_find(registry, adapter_id)

    if adapter == nil {
        return false
    }

    adapter.enabled = enabled
    return true
}

// ------------------------------------------------------------
// EXECUTION STATE
// ------------------------------------------------------------

adapter_begin_execution :: proc(
    registry: ^Adapter_Registry,
    adapter_id: string,
) -> bool {
    adapter := adapter_find(registry, adapter_id)

    if !adapter_is_runnable(adapter) {
        return false
    }

    adapter.status = .EXECUTING
    adapter.executions += 1

    return true
}

adapter_finish_execution :: proc(
    registry: ^Adapter_Registry,
    adapter_id: string,
    successful: bool,
    error_message: string,
) -> bool {
    adapter := adapter_find(registry, adapter_id)

    if adapter == nil {
        return false
    }

    if successful {
        adapter.successful_executions += 1
        adapter.status = .AVAILABLE
        adapter.health = .HEALTHY
        adapter.last_error = ""
    } else {
        adapter.failed_executions += 1
        adapter.status = .FAILED
        adapter.health = .BROKEN
        adapter.last_error = error_message
    }

    return true
}

// ============================================================
// 47-LANGUAGE DEPENDENCY DATABASE
// ============================================================

// Linux entries are primarily Ubuntu/APT package names.
// Windows entries are WinGet identifiers or manual instructions.
// Other package managers are handled by the platform resolver.
//
// Package names must be verified before being used for automatic
// installation. A package list is not proof of availability.

ADAPTER_DEPENDENCIES :: [47]Adapter_Dependency_Info {
    {"python", "python3", "python3;python3-dev;python3-venv;python3-pip", "Python.Python.3.12", "Python runtime and development headers."},
    {"c", "gcc", "build-essential;gcc;libc6-dev", "MSYS2.MSYS2", "Windows: install the UCRT64 GCC toolchain through MSYS2."},
    {"cpp", "g++", "build-essential;g++;cmake", "MSYS2.MSYS2", "Windows: install the UCRT64 GCC toolchain through MSYS2."},
    {"rust", "rustc", "rustc;cargo", "Rustlang.Rustup", "Rust toolchain; rustup is recommended for managing versions."},
    {"zig", "zig", "Manual official Zig archive", "Manual official Zig archive", "Download the official compiler release for the target platform."},
    {"d", "ldc2", "ldc;libphobos2-ldc-shared-dev", "Manual LDC installer", "LDC is the LLVM-based D compiler."},
    {"fortran", "gfortran", "gfortran;build-essential", "MSYS2.MSYS2", "Windows: install mingw-w64-ucrt-x86_64-gcc-fortran."},
    {"objc", "clang", "clang;gnustep-make;libgnustep-base-dev", "Manual LLVM and GNUstep", "Objective-C on Windows requires a compatible runtime and toolchain."},
    {"delphi", "Delphi compiler", "fp-compiler;fp-units-base", "Manual Delphi or Free Pascal", "Free Pascal is not a complete replacement for Embarcadero Delphi."},
    {"pascal", "fpc", "fp-compiler;fp-units-base;fp-units-fcl", "Free Pascal installer", "Free Pascal compiler and standard libraries."},
    {"go", "go", "golang-go", "GoLang.Go", "Official Go compiler and toolchain."},
    {"swift", "swift", "Manual official Swift toolchain", "Manual official Swift toolchain", "Use the official Swift distribution for the target platform."},
    {"cobol", "cobc", "gnucobol;gnucobol3", "Manual GnuCOBOL build", "GnuCOBOL package availability varies by Ubuntu release."},
    {"csharp", "dotnet", "Manual Microsoft .NET repository;dotnet-sdk-8.0", "Microsoft.DotNet.SDK.8", ".NET SDK required."},
    {"fsharp", "dotnet", "Manual Microsoft .NET repository;dotnet-sdk-8.0", "Microsoft.DotNet.SDK.8", ".NET SDK required."},
    {"vbnet", "dotnet", "Manual Microsoft .NET repository;dotnet-sdk-8.0", "Microsoft.DotNet.SDK.8", ".NET SDK required."},
    {"java", "java", "default-jdk", "EclipseAdoptium.Temurin.21.JDK", "JDK required; choose a supported Java version."},
    {"kotlin", "kotlinc", "kotlin;default-jdk", "Manual Kotlin compiler and JDK", "Kotlin compiler requires a Java runtime."},
    {"clojure", "clojure", "clojure;default-jdk", "Manual Clojure CLI and JDK", "Clojure CLI requires Java."},
    {"dart", "dart", "Manual official Dart APT repository", "Manual official Dart SDK", "Use the official Dart SDK distribution."},
    {"ruby", "ruby", "ruby-full;ruby-dev;build-essential", "RubyInstallerTeam.RubyWithDevKit", "Ruby with development tools."},
    {"xojo", "xojo", "Manual official Xojo installer", "Manual official Xojo installer", "Proprietary toolchain; license may be required."},
    {"basic", "fbc", "fbc", "Manual FreeBASIC installer", "FreeBASIC compiler."},
    {"vbscript", "cscript", "Unsupported", "Built-in Windows Script Host", "VBScript is Windows-specific; not a native Linux toolchain."},
    {"lua", "lua", "lua5.4;liblua5.4-dev", "Manual Lua distribution", "Lua runtime and development headers."},
    {"shell", "bash", "bash;coreutils;findutils", "Git.Git", "Windows: Git for Windows provides a Bash environment."},
    {"racket", "racket", "racket", "Racket.Racket", "Racket runtime and compiler."},
    {"lisp", "sbcl", "sbcl", "Manual SBCL installer", "Steel Bank Common Lisp."},
    {"ocaml", "ocaml", "ocaml;opam;dune", "Manual OCaml and OPAM installer", "OCaml compiler, package manager, and build system."},
    {"ml", "sml", "smlnj", "Manual Standard ML of New Jersey", "Standard ML of New Jersey toolchain."},
    {"julia", "julia", "Manual official Julia distribution", "JuliaLang.Julia", "Official Julia runtime."},
    {"haskell", "ghc", "ghc;cabal-install", "Manual GHCup installer", "GHC compiler and Cabal build tool."},
    {"elixir", "elixir", "elixir;erlang-base;erlang-dev", "Manual Erlang/OTP and Elixir", "Elixir requires Erlang/OTP."},
    {"r", "Rscript", "r-base;r-base-dev", "RProject.R", "R language runtime and development files."},
    {"matlab", "matlab", "Manual MathWorks installer", "Manual MathWorks installer", "Proprietary MATLAB license required. GNU Octave is a separate alternative."},
    {"perl", "perl", "perl;libperl-dev;cpanminus", "StrawberryPerl.StrawberryPerl", "Perl runtime and module manager."},
    {"sql", "sqlite3", "sqlite3;libsqlite3-dev;postgresql;postgresql-client;libpq-dev", "SQLite.SQLite;PostgreSQL.PostgreSQL", "SQLite and PostgreSQL client/server tooling."},
    {"foxpro", "foxpro", "Unsupported", "Legacy Visual FoxPro installer", "Visual FoxPro is discontinued and proprietary. Harbour is not a drop-in replacement."},
    {"pli", "Enterprise PL/I", "Manual IBM Enterprise PL/I", "Manual IBM Enterprise PL/I", "Proprietary IBM compiler and environment."},
    {"ladder", "Beremiz", "Manual Beremiz;MatIEC;OpenPLC Runtime;python3", "Manual Beremiz and compatible runtime", "PLC tooling and runtime configuration required."},
    {"prolog", "swipl", "swi-prolog", "SWI-Prolog installer", "SWI-Prolog runtime."},
    {"ada", "gnatmake", "gnat;gprbuild", "Manual GNAT toolchain", "GNAT compiler and GPRbuild."},
    {"nim", "nim", "nim", "Manual Nim installer", "Nim compiler; may also require a C compiler backend."},
    {"crystal", "crystal", "Manual official Crystal repository;libssl-dev;libgc-dev;libevent-dev", "Manual official Crystal installer", "Check supported Ubuntu release and platform before installation."},
    {"smalltalk", "gst", "Manual GNU Smalltalk build;build-essential", "Manual GNU Smalltalk or compatible environment", "GNU Smalltalk availability varies by platform."},
    {"oberon", "oberonc", "Manual Oxford Oberon-2 compiler", "Manual Oxford Oberon-2 compiler", "Use the Oxford Oberon-2 compiler/runtime selected for PCBench."},
    {"forth", "gforth", "gforth", "Manual Gforth installer", "Gforth runtime."},
}

// ------------------------------------------------------------
// DEPENDENCY LOOKUP
// ------------------------------------------------------------

adapter_dependency_get :: proc(
    adapter_id: string,
) -> ^Adapter_Dependency_Info {
    for i in 0..<len(ADAPTER_DEPENDENCIES) {
        if ADAPTER_DEPENDENCIES[i].adapter_id == adapter_id {
            return &ADAPTER_DEPENDENCIES[i]
        }
    }

    return nil
}

// ------------------------------------------------------------
// APPLY DEPENDENCY DATABASE TO REGISTRY
// ------------------------------------------------------------

adapter_apply_dependency_database :: proc(
    registry: ^Adapter_Registry,
) -> int {
    if !registry.initialized {
        return 0
    }

    applied := 0

    for i in 0..<len(registry.adapters) {
        adapter := &registry.adapters[i]
        dependency := adapter_dependency_get(adapter.adapter_id)

        if dependency == nil {
            adapter.dependency_notes = "No dependency record found"
            continue
        }

        adapter.required_tool = dependency.primary_tool
        adapter.linux_packages = dependency.linux_packages
        adapter.windows_packages = dependency.windows_packages
        adapter.dependency_notes = dependency.notes
        adapter.required_dependencies = dependency.linux_packages

        applied += 1
    }

    log_info("ADAPTER", "Dependency database applied")
    return applied
}

// ------------------------------------------------------------
// PLATFORM PROFILE DATABASE
// ------------------------------------------------------------

// Distribution IDs are normalized identifiers.
// These profiles identify package managers; they do not guarantee
// that every adapter package exists in every repository.

PLATFORM_PROFILES :: [34]Platform_Profile {
    // Debian / Ubuntu family
    {"ubuntu", "Ubuntu", .LINUX, .APT, "sudo apt install", "Ubuntu package repositories."},
    {"debian", "Debian", .LINUX, .APT, "sudo apt install", "Debian package repositories."},
    {"linuxmint", "Linux Mint", .LINUX, .APT, "sudo apt install", "Ubuntu or Debian package base."},
    {"pop", "Pop!_OS", .LINUX, .APT, "sudo apt install", "Ubuntu-based distribution."},
    {"elementary", "elementary OS", .LINUX, .APT, "sudo apt install", "Ubuntu-based distribution."},
    {"zorin", "Zorin OS", .LINUX, .APT, "sudo apt install", "Ubuntu-based distribution."},

    // Fedora / RHEL family
    {"fedora", "Fedora", .LINUX, .DNF, "sudo dnf install", "Fedora package repositories."},
    {"rhel", "Red Hat Enterprise Linux", .LINUX, .DNF, "sudo dnf install", "Repository access may require a subscription."},
    {"rocky", "Rocky Linux", .LINUX, .DNF, "sudo dnf install", "RHEL-compatible distribution."},
    {"almalinux", "AlmaLinux", .LINUX, .DNF, "sudo dnf install", "RHEL-compatible distribution."},
    {"centos", "CentOS Stream", .LINUX, .DNF, "sudo dnf install", "CentOS Stream package repositories."},

    // Arch family
    {"arch", "Arch Linux", .LINUX, .PACMAN, "sudo pacman -S", "Official repositories; AUR requires separate handling."},
    {"manjaro", "Manjaro", .LINUX, .PACMAN, "sudo pacman -S", "Arch-based distribution with its own repositories."},
    {"endeavouros", "EndeavourOS", .LINUX, .PACMAN, "sudo pacman -S", "Arch-based distribution."},

    // SUSE family
    {"opensuse-tumbleweed", "openSUSE Tumbleweed", .LINUX, .ZYPPER, "sudo zypper install", "Rolling-release package repositories."},
    {"opensuse-leap", "openSUSE Leap", .LINUX, .ZYPPER, "sudo zypper install", "Stable-release package repositories."},
    {"opensuse", "openSUSE", .LINUX, .ZYPPER, "sudo zypper install", "Uses the Zypper package manager."},

    // Other Linux distributions
    {"alpine", "Alpine Linux", .LINUX, .APK, "sudo apk add", "Alpine package repositories."},
    {"gentoo", "Gentoo", .LINUX, .PORTAGE, "sudo emerge --ask", "Source-based package management."},
    {"void", "Void Linux", .LINUX, .XBPS, "sudo xbps-install", "Void package repositories."},
    {"nixos", "NixOS", .LINUX, .NIX, "nix profile install", "Nix packages use attribute names, not APT package names."},

    // Windows
    {"windows-winget", "Windows", .WINDOWS, .WINGET, "winget install", "Windows Package Manager."},
    {"windows-chocolatey", "Windows", .WINDOWS, .CHOCOLATEY, "choco install", "Chocolatey package repositories."},
    {"windows-scoop", "Windows", .WINDOWS, .SCOOP, "scoop install", "Scoop buckets."},
    {"windows-msys2", "Windows", .WINDOWS, .MSYS2, "pacman -S", "Run inside the appropriate MSYS2 environment, such as UCRT64."},

    // macOS
    {"macos-homebrew", "macOS", .MACOS, .HOMEBREW, "brew install", "Homebrew formulae and casks."},
    {"macos-macports", "macOS", .MACOS, .MACPORTS, "sudo port install", "MacPorts ports collection."},

    // FreeBSD
    {"freebsd-pkg", "FreeBSD", .FREEBSD, .FREEBSD_PKG, "sudo pkg install", "FreeBSD binary packages."},
    {"freebsd-ports", "FreeBSD", .FREEBSD, .FREEBSD_PORTS, "make install clean", "FreeBSD Ports Collection."},

    // OpenBSD
    {"openbsd", "OpenBSD", .OPENBSD, .OPENBSD_PKG_ADD, "doas pkg_add", "OpenBSD package repository."},

    // NetBSD
    {"netbsd-pkgin", "NetBSD", .NETBSD, .NETBSD_PKGIN, "sudo pkgin install", "pkgin binary package manager."},
    {"netbsd-pkgsrc", "NetBSD", .NETBSD, .NETBSD_PKG_SRC, "make install", "pkgsrc source package collection."},

    // DragonFly BSD
    {"dragonfly-pkg", "DragonFly BSD", .DRAGONFLY_BSD, .DRAGONFLY_PKG, "sudo pkg install", "DragonFly BSD binary packages."},
    {"dragonfly-dports", "DragonFly BSD", .DRAGONFLY_BSD, .DRAGONFLY_DPORTS, "make install", "DPorts collection."},
}

// ------------------------------------------------------------
// PLATFORM LOOKUP
// ------------------------------------------------------------

platform_profile_find :: proc(
    profile_id: string,
) -> ^Platform_Profile {
    for i in 0..<len(PLATFORM_PROFILES) {
        if PLATFORM_PROFILES[i].profile_id == profile_id {
            return &PLATFORM_PROFILES[i]
        }
    }

    return nil
}

platform_profile_count :: proc() -> int {
    return len(PLATFORM_PROFILES)
}

// ------------------------------------------------------------
// PACKAGE MANAGER DISPLAY
// ------------------------------------------------------------

package_manager_string :: proc(
    manager: Package_Manager,
) -> string {
    switch manager {
    case .APT:              return "APT"
    case .DNF:              return "DNF"
    case .PACMAN:           return "Pacman"
    case .ZYPPER:           return "Zypper"
    case .APK:              return "APK"
    case .PORTAGE:          return "Portage"
    case .XBPS:             return "XBPS"
    case .NIX:              return "Nix"

    case .WINGET:           return "WinGet"
    case .CHOCOLATEY:       return "Chocolatey"
    case .SCOOP:            return "Scoop"
    case .MSYS2:            return "MSYS2"

    case .HOMEBREW:         return "Homebrew"
    case .MACPORTS:         return "MacPorts"

    case .FREEBSD_PKG:      return "FreeBSD pkg"
    case .FREEBSD_PORTS:    return "FreeBSD Ports"
    case .OPENBSD_PKG_ADD:  return "OpenBSD pkg_add"
    case .NETBSD_PKGIN:     return "NetBSD pkgin"
    case .NETBSD_PKG_SRC:   return "NetBSD pkgsrc"
    case .DRAGONFLY_PKG:    return "DragonFly pkg"
    case .DRAGONFLY_DPORTS: return "DragonFly DPorts"

    case .MANUAL:           return "Manual"
    }

    return "Unknown"
}

dependency_support_string :: proc(
    support: Dependency_Support,
) -> string {
    switch support {
    case .PACKAGE_LIST_PRESENT:
        return "Package list present"

    case .MANUAL_REQUIRED:
        return "Manual installation or package mapping required"

    case .UNSUPPORTED:
        return "Unsupported on this operating system"

    case .UNVERIFIED:
        return "Package mapping requires verification"
    }

    return "Unknown"
}

// ------------------------------------------------------------
// PLATFORM DEPENDENCY RESOLUTION
// ------------------------------------------------------------

// This resolver currently has package lists for APT and WinGet.
// Other recognized package managers return a manual status until
// their language-specific package identifiers are verified.

adapter_dependency_resolve :: proc(
    adapter_id: string,
    profile_id: string,
) -> Adapter_Dependency_Recommendation {
    recommendation: Adapter_Dependency_Recommendation

    recommendation.adapter_id = adapter_id
    recommendation.profile_id = profile_id
    recommendation.package_manager = .MANUAL
    recommendation.support = .MANUAL_REQUIRED
    recommendation.packages = ""
    recommendation.install_command = ""
    recommendation.notes = "No dependency mapping available."

    dependency := adapter_dependency_get(adapter_id)
    profile := platform_profile_find(profile_id)

    if dependency == nil || profile == nil {
        recommendation.notes = "Unknown adapter or platform profile."
        return recommendation
    }

    recommendation.package_manager = profile.package_manager
    recommendation.install_command = profile.install_command
    recommendation.notes = dependency.notes

    // VBScript is tied to Windows Script Host.
    if adapter_id == "vbscript" &&
       profile.operating_system != .WINDOWS {
        recommendation.support = .UNSUPPORTED
        recommendation.notes = "VBScript requires Windows Script Host."
        return recommendation
    }

    // Visual FoxPro is legacy and platform-specific.
    if adapter_id == "foxpro" &&
       profile.operating_system != .WINDOWS {
        recommendation.support = .UNSUPPORTED
        recommendation.notes = "Visual FoxPro is a legacy Windows toolchain."
        return recommendation
    }

    switch profile.package_manager {
    case .APT:
        recommendation.packages = dependency.linux_packages
        recommendation.support = .UNVERIFIED
        recommendation.notes = "APT package list supplied; verify package availability and any manual repository requirements before installation."

    case .WINGET:
        recommendation.packages = dependency.windows_packages
        recommendation.support = .UNVERIFIED
        recommendation.notes = "WinGet identifiers or manual installation notes supplied; verify availability before installation."

    case:
        recommendation.support = .MANUAL_REQUIRED
        recommendation.packages = "No verified package mapping yet."
        recommendation.notes = "Package manager recognized. Language-specific package identifiers still need to be added and verified."
    }

    return recommendation
}

// ------------------------------------------------------------
// PLATFORM DEPENDENCY DISPLAY
// ------------------------------------------------------------

adapter_dependency_print_for_profile :: proc(
    adapter_id: string,
    profile_id: string,
) {
    recommendation := adapter_dependency_resolve(
        adapter_id,
        profile_id,
    )

    fmt.println("PCBench Platform Dependency Information")
    fmt.println("----------------------------------------")

    fmt.printf("Adapter: %s\n", recommendation.adapter_id)
    fmt.printf("Platform profile: %s\n", recommendation.profile_id)

    fmt.printf(
        "Package manager: %s\n",
        package_manager_string(recommendation.package_manager),
    )

    fmt.printf(
        "Support: %s\n",
        dependency_support_string(recommendation.support),
    )

    fmt.printf("Packages: %s\n", recommendation.packages)
    fmt.printf("Install command: %s\n", recommendation.install_command)
    fmt.printf("Notes: %s\n", recommendation.notes)
}

// ------------------------------------------------------------
// PLATFORM PROFILE DISPLAY
// ------------------------------------------------------------

platform_profile_print_all :: proc() {
    fmt.println("PCBench Platform Profiles")
    fmt.println("=========================")

    for profile in PLATFORM_PROFILES {
        fmt.printf(
            "%s | %s | %s | %s\n",
            profile.profile_id,
            profile.family,
            package_manager_string(profile.package_manager),
            profile.install_command,
        )
    }

    fmt.printf(
        "\nTotal platform profiles: %d\n",
        len(PLATFORM_PROFILES),
    )
}

// ------------------------------------------------------------
// DEPENDENCY DISPLAY
// ------------------------------------------------------------

adapter_dependency_print :: proc(
    adapter_id: string,
) {
    dependency := adapter_dependency_get(adapter_id)

    if dependency == nil {
        fmt.println("Dependency record not found")
        return
    }

    fmt.println("PCBench Dependency Information")
    fmt.println("-------------------------------")

    fmt.printf("Adapter: %s\n", dependency.adapter_id)
    fmt.printf("Primary tool: %s\n", dependency.primary_tool)
    fmt.printf("Linux packages: %s\n", dependency.linux_packages)
    fmt.printf("Windows packages: %s\n", dependency.windows_packages)
    fmt.printf("Notes: %s\n", dependency.notes)
}

adapter_dependency_count :: proc() -> int {
    return len(ADAPTER_DEPENDENCIES)
}

adapter_dependency_print_all :: proc() {
    fmt.println("PCBench Dependency Database")
    fmt.println("===========================")

    for dependency in ADAPTER_DEPENDENCIES {
        fmt.printf(
            "%s | %s | Linux: %s | Windows: %s\n",
            dependency.adapter_id,
            dependency.primary_tool,
            dependency.linux_packages,
            dependency.windows_packages,
        )
    }

    fmt.printf(
        "\nTotal dependency records: %d\n",
        len(ADAPTER_DEPENDENCIES),
    )

    fmt.printf(
        "Platform profiles: %d\n",
        platform_profile_count(),
    )
}

// ------------------------------------------------------------
// ADAPTER COUNTS
// ------------------------------------------------------------

adapter_count :: proc(
    registry: ^Adapter_Registry,
) -> int {
    return len(registry.adapters)
}

adapter_count_available :: proc(
    registry: ^Adapter_Registry,
) -> int {
    count := 0

    for adapter in registry.adapters {
        if adapter.status == .AVAILABLE && adapter.enabled {
            count += 1
        }
    }

    return count
}

adapter_count_unavailable :: proc(
    registry: ^Adapter_Registry,
) -> int {
    count := 0

    for adapter in registry.adapters {
        if adapter.status == .UNAVAILABLE {
            count += 1
        }
    }

    return count
}

adapter_count_enabled :: proc(
    registry: ^Adapter_Registry,
) -> int {
    count := 0

    for adapter in registry.adapters {
        if adapter.enabled {
            count += 1
        }
    }

    return count
}

// ------------------------------------------------------------
// STATUS DISPLAY
// ------------------------------------------------------------

adapter_status_string :: proc(
    status: Adapter_Status,
) -> string {
    switch status {
    case .UNREGISTERED: return "Unregistered"
    case .REGISTERED:   return "Registered"
    case .AVAILABLE:    return "Available"
    case .UNAVAILABLE:  return "Unavailable"
    case .EXECUTING:    return "Executing"
    case .FAILED:       return "Failed"
    }

    return "Unknown"
}

adapter_health_string :: proc(
    health: Adapter_Health,
) -> string {
    switch health {
    case .UNKNOWN: return "Unknown"
    case .HEALTHY: return "Healthy"
    case .WARNING: return "Warning"
    case .BROKEN:  return "Broken"
    }

    return "Unknown"
}

adapter_kind_string :: proc(
    kind: Adapter_Kind,
) -> string {
    switch kind {
    case .INTERPRETED: return "Interpreted"
    case .COMPILED:    return "Compiled"
    case .HYBRID:      return "Hybrid"
    case .DATABASE:    return "Database"
    case .AUTOMATION:  return "Automation"
    case .UNKNOWN:     return "Unknown"
    }

    return "Unknown"
}

// ------------------------------------------------------------
// REGISTRY DISPLAY
// ------------------------------------------------------------

adapter_registry_print :: proc(
    registry: ^Adapter_Registry,
) {
    fmt.println("PCBench Adapter Registry")
    fmt.println("========================")

    for adapter in registry.adapters {
        fmt.printf(
            "%s | %s | %s | %s\n",
            adapter.adapter_name,
            adapter.language,
            adapter.component,
            adapter_status_string(adapter.status),
        )
    }

    fmt.printf("\nTotal adapters: %d\n", len(registry.adapters))
    fmt.printf("Available: %d\n", adapter_count_available(registry))
    fmt.printf("Unavailable: %d\n", adapter_count_unavailable(registry))
}

// ------------------------------------------------------------
// DETAILED ADAPTER DISPLAY
// ------------------------------------------------------------

adapter_print_details :: proc(
    adapter: ^Benchmark_Adapter,
) {
    if adapter == nil {
        fmt.println("Adapter not found")
        return
    }

    fmt.println("Adapter Details")
    fmt.println("---------------")

    fmt.printf("ID: %s\n", adapter.adapter_id)
    fmt.printf("Name: %s\n", adapter.adapter_name)
    fmt.printf("Language: %s\n", adapter.language)
    fmt.printf("Language version: %s\n", adapter.language_version)
    fmt.printf("Kind: %s\n", adapter_kind_string(adapter.kind))

    fmt.printf("Component: %s\n", adapter.component)

    fmt.printf("Executable: %s\n", adapter.executable)
    fmt.printf("Compiler: %s\n", adapter.compiler_path)
    fmt.printf("Compiler version: %s\n", adapter.compiler_version)

    fmt.printf("Status: %s\n", adapter_status_string(adapter.status))
    fmt.printf("Health: %s\n", adapter_health_string(adapter.health))

    fmt.printf("Enabled: %t\n", adapter.enabled)
    fmt.printf("Compile required: %t\n", adapter.compile_required)
    fmt.printf("Timeout: %d seconds\n", adapter.timeout_seconds)

    fmt.printf("Required tool: %s\n", adapter.required_tool)
    fmt.printf("Linux packages: %s\n", adapter.linux_packages)
    fmt.printf("Windows packages: %s\n", adapter.windows_packages)
    fmt.printf("Dependency notes: %s\n", adapter.dependency_notes)

    fmt.printf("Availability: %s\n", adapter.availability_reason)
    fmt.printf("Last error: %s\n", adapter.last_error)

    fmt.printf("Executions: %d\n", adapter.executions)
    fmt.printf("Successful: %d\n", adapter.successful_executions)
    fmt.printf("Failed: %d\n", adapter.failed_executions)
}
