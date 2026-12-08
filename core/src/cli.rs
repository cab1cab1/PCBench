use clap::{Parser, Subcommand, ValueEnum};

#[derive(Parser)]
#[command(
    name = "pcbench",
    version,
    about = "Cross-platform PC hardware benchmarking suite"
)]
pub struct Cli {
    #[command(subcommand)]
    pub command: Option<Commands>,
}

#[derive(Subcommand)]
pub enum Commands {
    /// Show system information
    Info,

    /// Configure PCBench for this computer
    ///
    /// With no options, starts the interactive setup process.
    Setup {
        /// Operating system
        #[arg(long, value_enum)]
        os: Option<OperatingSystem>,

        /// Linux distribution or OS version
        #[arg(long)]
        distro: Option<String>,

        /// Package manager
        #[arg(long, value_enum)]
        package_manager: Option<PackageManager>,

        /// System architecture
        #[arg(long, value_enum)]
        architecture: Option<Architecture>,

        /// Skip automatic platform detection
        #[arg(long)]
        manual: bool,

        /// Offer to install missing dependencies
        #[arg(long)]
        install_dependencies: bool,

        /// Skip installation confirmation prompts
        #[arg(long, requires = "install_dependencies")]
        yes: bool,
    },

    /// Display or inspect the active platform configuration
    Platform {
        #[command(subcommand)]
        action: PlatformCommands,
    },

    /// List available benchmarks
    List,

    /// Run benchmarks, optionally filtered by category and/or language
    Run {
        /// Only run this category (e.g. CPU, RAM)
        #[arg(short, long)]
        category: Option<String>,

        /// Only run benchmarks written in this language (e.g. Go, Ruby)
        #[arg(short, long)]
        language: Option<String>,
    },

    /// Show run history, or the details of one run
    History {
        /// Run ID to show in detail
        run_id: Option<String>,
    },

    /// Export all stored results
    Export {
        /// Output file path
        #[arg(short, long)]
        output: String,

        /// Export format: json or csv
        #[arg(short, long, default_value = "json")]
        format: String,
    },
}

#[derive(Subcommand)]
pub enum PlatformCommands {
    /// Display the currently configured platform
    Show,

    /// Detect the current operating system and package manager
    Detect,

    /// Change the platform configuration
    Set {
        /// Operating system
        #[arg(long, value_enum)]
        os: OperatingSystem,

        /// Distribution or OS version
        #[arg(long)]
        distro: Option<String>,

        /// Package manager
        #[arg(long, value_enum)]
        package_manager: Option<PackageManager>,

        /// System architecture
        #[arg(long, value_enum)]
        architecture: Option<Architecture>,
    },
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, ValueEnum)]
pub enum OperatingSystem {
    Linux,
    Windows,
    Macos,
    Freebsd,
    Openbsd,
    Netbsd,
    Dragonfly,
    Other,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, ValueEnum)]
pub enum PackageManager {
    Apt,
    Dnf,
    Pacman,
    Zypper,
    Apk,
    Portage,
    Xbps,
    Nix,

    Winget,
    Chocolatey,
    Scoop,
    Msys2,

    Homebrew,
    Macports,

    FreebsdPkg,
    FreebsdPorts,

    OpenbsdPkgAdd,

    NetbsdPkgin,
    NetbsdPkgsrc,

    DragonflyPkg,
    DragonflyDports,

    Manual,
}

#[derive(Clone, Copy, Debug, PartialEq, Eq, ValueEnum)]
pub enum Architecture {
    X86,
    X86_64,
    Arm32,
    Arm64,
    Riscv64,
    Other,
}
