#!/usr/bin/env bash

# Define the current flavor based on the script directory
CURRENT_FLAVOR=$(basename "$(dirname "$(readlink -f "$0")")")

# Define the dotfiles directory
DOTFILES_DIR="$HOME/.dotfiles"

create_link() {
    PREFIX="$1"
    SOURCE="$2"
    DESTINATION="$3"
    DESTINATION_PATH=$(dirname "$DESTINATION")

    if [ ! -d "$DESTINATION_PATH" ]; then
        echo "$PREFIX mkdir -vp $DESTINATION_PATH"
        $PREFIX mkdir -vp "$DESTINATION_PATH"
    fi

    if [ -f "$DESTINATION" ] || [ -L "$DESTINATION" ]; then
        echo "$PREFIX mv -v \"$DESTINATION\" \"$DESTINATION.original\""
        $PREFIX mv -v "$DESTINATION" "$DESTINATION.original"
    fi

    echo "$PREFIX ln -s \"$SOURCE\" \"$DESTINATION\""
    $PREFIX ln -s "$SOURCE" "$DESTINATION"
}

install_bw() {
    echo "Installing Bitwarden CLI..." </dev/tty
    local tmp_dir
    tmp_dir=$(mktemp -d)
    curl -fL "https://bitwarden.com/download/?app=cli&platform=linux" --output "$tmp_dir/bw.zip"
    unzip -o "$tmp_dir/bw.zip" -d "$tmp_dir"
    mkdir -p "$HOME/.local/bin"
    install -m 755 "$tmp_dir/bw" "$HOME/.local/bin/bw"
    rm -rf "$tmp_dir"
    echo "Bitwarden CLI installed successfully." </dev/tty
}

install_uv() {
    echo "Installing UV..." </dev/tty
    curl -LsSf https://astral.sh/uv/install.sh | sh
    source "$HOME/.local/bin/env"
}

install_ohmyzsh() {
    echo "Installing Oh My Zsh..." </dev/tty
    RUNZSH=no sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)"
}

install_codex() {
    echo "Installing OpenAI Codex CLI..." </dev/tty
    sudo npm install -g @openai/codex
}

install_go2dir() {
    echo "Installing Go2Dir..." </dev/tty
    curl https://raw.githubusercontent.com/alexandreprates/go2dir/master/install | bash
}

# Check if dotfiles directory exists
if [ ! -d "$DOTFILES_DIR" ]; then
    echo "Error: Dotfiles directory $DOTFILES_DIR not found!"
    echo "Please ensure the dotfiles repository is cloned to $DOTFILES_DIR"
    exit 1
fi

echo "Configuring $CURRENT_FLAVOR flavor..."

echo "Creating symlinks..."
# Change to dotfiles directory to ensure proper path resolution
cd "$DOTFILES_DIR"

while IFS= read -r -d '' SOURCE; do
    # Get the relative path from the home directory
    RELATIVE_PATH="${SOURCE#$DOTFILES_DIR/flavors/$CURRENT_FLAVOR/home/}"

    # Convert underscore prefix to dot prefix for dotfiles
    DESTINATION_FILE=$(echo "$RELATIVE_PATH" | sed 's/^_/\./')

    # Build the full destination path (always under $HOME, no sudo needed)
    DESTINATION="$HOME/$DESTINATION_FILE"

    create_link "" "$SOURCE" "$DESTINATION"
done < <(find "$DOTFILES_DIR/flavors/$CURRENT_FLAVOR/home" -type f -print0)
touch "$HOME/.bash_secrets"

sudo apt update
sudo apt install -y $(cat "$DOTFILES_DIR/flavors/$CURRENT_FLAVOR/packages.txt")

install_ohmyzsh
install_bw
install_uv
install_codex
install_go2dir

# Oh My Zsh installer replaces ~/.zshrc, so restore the dotfiles link
rm -f "$HOME/.zshrc"
ln -s "$DOTFILES_DIR/flavors/$CURRENT_FLAVOR/home/_zshrc" "$HOME/.zshrc"

echo "$CURRENT_FLAVOR configuration complete!"
