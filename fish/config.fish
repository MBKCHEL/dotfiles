if status is-interactive
    sysprint
    zoxide init fish | source
end

set -x QT_QPA_PLATFORMTHEME qt6ct

fish_add_path $HOME/.spicetify

fish_add_path $HOME/.local/bin
fish_add_path $HOME/.cargo/bin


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
