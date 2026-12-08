
#!/usr/bin/env bash
set -Ee

echo "======================================"
echo "       PCBench Development Setup"
echo "======================================"

# 1. System packages
echo "[1/6] Installing Ubuntu packages..."

sudo apt update

sudo apt install -y \
  build-essential \
  gcc g++ clang llvm lld \
  gfortran gdc \
  make cmake ninja-build meson \
  pkg-config \
  git git-lfs curl wget \
  unzip zip xz-utils \
  python3 python3-dev python3-pip python3-venv \
  golang-go \
  default-jdk \
  ruby-full perl \
  bash dash shellcheck \
  lua5.4 liblua5.4-dev \
  fp-compiler fp-utils fp-units-fcl \
  racket sbcl clojure \
  swi-prolog \
  ghc cabal-install \
  r-base \
  ocaml opam \
  elixir \
  sqlite3 libsqlite3-dev \
  postgresql postgresql-client libpq-dev \
  gnucobol \
  gdb valgrind \
  linux-tools-common \
  linux-tools-generic \
  htop jq ca-certificates \
  libsdl2-dev \
  libgnustep-base-dev \
  gnustep-make \
  libobjc-dev \
  octave \
  libvulkan-dev \
  vulkan-tools \
  glslang-tools \
  ocl-icd-opencl-dev \
  opencl-headers \
  default-jre \
  kotlin

# 2. Rust
echo "[2/6] Installing Rust..."

if ! command -v rustc >/dev/null 2>&1; then
  curl --proto '=https' --tlsv1.2 -sSf \
    https://sh.rustup.rs -o /tmp/rustup-init.sh

  sh /tmp/rustup-init.sh -y
  rm -f /tmp/rustup-init.sh
fi

source "$HOME/.cargo/env"
rustup component add rustfmt clippy

# 3. .NET SDK (C#, F#, Visual Basic)
echo "[3/6] Installing .NET 10 SDK..."

if ! command -v dotnet >/dev/null 2>&1; then
  curl -fsSL \
    https://dot.net/v1/dotnet-install.sh \
    -o /tmp/dotnet-install.sh

  bash /tmp/dotnet-install.sh --channel 10.0

  rm -f /tmp/dotnet-install.sh
fi

export DOTNET_ROOT="$HOME/.dotnet"
export PATH="$DOTNET_ROOT:$DOTNET_ROOT/tools:$PATH"

# 4. Julia
echo "[4/6] Installing Julia..."

if ! command -v julia >/dev/null 2>&1; then
  curl -fsSL \
    https://install.julialang.org \
    -o /tmp/julia-install.sh

  sh /tmp/julia-install.sh -y

  rm -f /tmp/julia-install.sh
fi

# 5. Python environment
echo "[5/6] Configuring Python..."

python3 -m venv .venv

source .venv/bin/activate

python -m pip install --upgrade pip
python -m pip install -r requirements.txt

# 6. Verification
echo "[6/6] Checking installed toolchains..."

check_tool() {
  local name="$1"
  shift

  if command -v "$name" >/dev/null 2>&1; then
    echo "[FOUND] $name"
    "$@" || echo "[WARNING] Could not retrieve version for $name"
  else
    echo "[MISSING] $name"
  fi
}

check_tool gcc gcc --version
check_tool g++ g++ --version
check_tool clang clang --version
check_tool rustc rustc --version
check_tool cargo cargo --version
check_tool python3 python3 --version
check_tool go go version
check_tool java java --version
check_tool ruby ruby --version
check_tool perl perl --version
check_tool lua lua -v
check_tool fpc fpc -iV
check_tool ghc ghc --version
check_tool racket racket --version
check_tool sbcl sbcl --version
check_tool elixir elixir --version
check_tool swipl swipl --version
check_tool gfortran gfortran --version
check_tool gdc gdc --version
check_tool ocaml ocaml --version
check_tool sqlite3 sqlite3 --version
check_tool cobc cobc --version
check_tool R R --version
check_tool julia julia --version
check_tool dotnet dotnet --version
check_tool kotlin kotlin -version
check_tool octave octave --version
check_tool fbc fbc --version

echo "======================================"
echo " PCBench setup completed!"
echo " Review any [MISSING] entries above."
echo " Gen jus ChatGPT anything that's missing"
echo " I really don't care man it's not that deep"
echo "======================================"