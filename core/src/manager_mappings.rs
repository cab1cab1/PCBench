#[derive(Debug, Clone, Copy, PartialEq, Eq)]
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
    MacPorts,
    FreeBsdPkg,
    FreeBsdPorts,
    OpenBsdPkg,
    NetBsdPkgin,
    NetBsdPkgsrc,
    DragonFlyPkg,
    DragonFlyDPorts,
    Unknown,
}

#[derive(Debug, Clone, Copy, PartialEq, Eq)]
pub enum MappingStatus {
    Supported,
    ManualRequired,
    Unsupported,
}

pub fn detect_manager(os: &str, distro: &str) -> PackageManager {
    match (os.to_lowercase().as_str(), distro.to_lowercase().as_str()) {
        ("windows", _) => PackageManager::Winget,
        ("macos", "macports") => PackageManager::MacPorts,
        ("macos", _) => PackageManager::Homebrew,

        ("linux", "ubuntu" | "debian" | "mint" | "pop") => PackageManager::Apt,
        ("linux", "fedora" | "rhel" | "rocky" | "almalinux") => PackageManager::Dnf,
        ("linux", "arch" | "manjaro" | "endeavouros") => PackageManager::Pacman,
        ("linux", "opensuse" | "opensuse-tumbleweed" | "opensuse-leap") => PackageManager::Zypper,
        ("linux", "alpine") => PackageManager::Apk,
        ("linux", "gentoo") => PackageManager::Portage,
        ("linux", "void") => PackageManager::Xbps,
        ("linux", "nixos") => PackageManager::Nix,

        ("freebsd", _) => PackageManager::FreeBsdPkg,
        ("openbsd", _) => PackageManager::OpenBsdPkg,
        ("netbsd", _) => PackageManager::NetBsdPkgin,
        ("dragonfly", _) => PackageManager::DragonFlyPkg,

        _ => PackageManager::Unknown,
    }
}

pub fn manager_command(manager: PackageManager) -> &'static str {
    match manager {
        PackageManager::Apt => "apt",
        PackageManager::Dnf => "dnf",
        PackageManager::Pacman => "pacman",
        PackageManager::Zypper => "zypper",
        PackageManager::Apk => "apk",
        PackageManager::Portage => "emerge",
        PackageManager::Xbps => "xbps-install",
        PackageManager::Nix => "nix",
        PackageManager::Winget => "winget",
        PackageManager::Chocolatey => "choco",
        PackageManager::Scoop => "scoop",
        PackageManager::Msys2 => "pacman",
        PackageManager::Homebrew => "brew",
        PackageManager::MacPorts => "port",
        PackageManager::FreeBsdPkg => "pkg",
        PackageManager::FreeBsdPorts => "make",
        PackageManager::OpenBsdPkg => "pkg_add",
        PackageManager::NetBsdPkgin => "pkgin",
        PackageManager::NetBsdPkgsrc => "bmake",
        PackageManager::DragonFlyPkg => "pkg",
        PackageManager::DragonFlyDPorts => "make",
        PackageManager::Unknown => "",
    }
}

pub fn mapping_status(manager: PackageManager) -> MappingStatus {
    match manager {
        PackageManager::Unknown => MappingStatus::Unsupported,
        _ => MappingStatus::Supported,
    }
}
