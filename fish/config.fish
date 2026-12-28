if status is-interactive
sysprint
zoxide init fish | source
starship init fish | source
end

set -x QT_QPA_PLATFORMTHEME qt6ct

fish_add_path $HOME/.spicetify

fish_add_path $HOME/.local/bin
fish_add_path $HOME/.cargo/bin


set -g fish_greeting

# Keep the user's Neovim config and plugins when running `sudo nvim`.
function sudo --description 'Run sudo, with user Neovim config for sudo nvim'
    if test (count $argv) -ge 1; and test "$argv[1]" = nvim
        set -l env_bin (command -v env)
        set -l nvim_bin (command -v nvim)
        set -l user_path (string join : $PATH)
        command sudo "$env_bin" XDG_CONFIG_HOME="$HOME/.config" XDG_DATA_HOME="$HOME/.local/share" PATH="$user_path" RUSTUP_HOME="$HOME/.rustup" "$nvim_bin" $argv[2..]
        return $status
    end
    command sudo $argv
end

# alias
alias v="nvim"
alias cbr="cargo build --release"
alias cr="cargo run"
alias crr="cargo run --release"
alias cb="cargo build"
alias gc="git commit"
alias ga="git add"
alias gst="git status"
alias gcl="git clone"
alias gp="git push"
alias gpl="git pull"
alias gd="git diff"
alias cch="cargo check"
alias nv="nvibrant"

# fn take from Oh My Zsh
function take
mkdir -p $argv[1] && cd $argv[1]
end

function niric
v ~/.config/niri/config.kdl
end

function syspc
v ~/.config/sysprint/config.lua
end

function up
sudo pacman -Syu
end

function gac
if test (count $argv) -eq 0
git add . && git commit
else
git add . && git commit -m "$argv"
end
end

function ct
cat (find ~ -maxdepth 1 -iname "token.txt")
end

# Write multiline text to a file until EOF
function eof
if test -z "$argv[1]"
echo "Usage: eof <filename>"
return 1
end

printf "" > "$argv[1]"
echo "Type your text (enter EOF on a new line to save):"

set -l IFS
while read -l line
if test "$line" = "EOF"
break
end
printf "%s\n" "$line" >> "$argv[1]"
end
end
