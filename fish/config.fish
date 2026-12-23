function fish_prompt -d "Write out the prompt"
    # This shows up as USER@HOST /home/user/ >, with the directory colored
    # $USER and $hostname are set by fish, so you can just use them
    # instead of using `whoami` and `hostname`
    printf '%s@%s %s%s%s > ' $USER $hostname \
        (set_color $fish_color_cwd) (prompt_pwd) (set_color normal)
end

if status is-interactive # Commands to run in interactive sessions can go here

    # Pokeget greeting
    set fish_greeting
    pokeget random --hide-name

    # Use starship
    starship init fish | source
    if test -f ~/.local/state/quickshell/user/generated/terminal/sequences.txt
        cat ~/.local/state/quickshell/user/generated/terminal/sequences.txt
    end

    ########## Aliases ##########
    alias pamcan pacman
    alias ls 'eza --icons'
    alias clear "printf '\033[2J\033[3J\033[1;1H'"
    alias q 'qs -c ii'
    alias cls clear
    alias venv-which 'echo $VIRTUAL_ENV'
    alias vi nvim
    alias oc opencode
    alias llama.cpp-cuda-build 'cmake -B build -DGGML_CUDA=ON && cmake --build build --config Release'
    alias wifi-password 'nmcli device wifi show-password'
    alias update 'sudo pacman -Syu && yay'

    ########## Completions ##########
    # Suggest existing environments (optional)
    complete \
        --command venv-new \
        --arguments '(ls ~/.virtualenvs)' \
        --description 'Name for new environment'

    # Complete env names from ~/.virtualenvs
    complete \
        --command venv-activate \
        --arguments '(ls ~/.virtualenvs)' \
        --description 'Virtual environment name'

    # Completion for remove-venv: list directories in ~/.virtualenvs
    complete -c venv-remove -a "(ls ~/.virtualenvs)" --description 'Remove virtual environment'
end

########## Environment variables ##########
# Set fish auto suggestion color
set fish_color_autosuggestion '#808080'

# Set default editor as neovim
set -gx EDITOR nvim

# term2alpha for nvim alpha images config (use: catimg -H 30 pfp.png | term2alpha > header.lua)
set -gx PATH $HOME/.term2alpha/bin $PATH

# Scripts for loading and backing up dotfiles
set -gx PATH $HOME/.local/bin $PATH

# Add LLAMA.CPP binaries
set -gx PATH $HOME/llama.cpp/build/bin $PATH

# Gitcredentials storage
set -gx GCM_CREDENTIAL_STORE secretservice

# Set ssh auth socket, needed for ssh-agent with systemctl ssh-agent.service (gotta touch this beforehand, as well)
set -gx SSH_AUTH_SOCK $XDG_RUNTIME_DIR/ssh-agent.socket

##### Source secrets if present #####
if test -f ~/.config/fish/secrets.fish
    source ~/.config/fish/secrets.fish
end

########### Functions ###########
# Dolphin open function
function dopen
    dolphin . &
    disown
end

# Docker compose functions
function dcup
    docker-compose up 2>&1 | cat $argv
end

function dcup-build
    docker-compose up --build 2>&1 | cat $argv
end

function dcdown
    docker-compose down 2>&1 | cat $argv
end

# Reload quickshell
function quickshell-reload
    killall qs 2>/dev/null
    qs -c end4-pC >/dev/null 2>&1 & disown
end

# nvidia-smi function for checking hardware
function nvthrottle
    watch -n 1 "nvidia-smi -q -d PERFORMANCE,TEMPERATURE"
end

# Makes new python virtual environment
# Also updates kernelspec with the new kernel
# And installs ipykernel in the venv
function venv-new
    if test (count $argv) -ne 1
        echo "Usage: venv-new <env_name>"
        return 1
    end

    set env_name $argv[1]
    set env_path ~/.virtualenvs/$env_name

    echo ">>> Creating uv environment: $env_path"
    uv venv $env_path

    echo ">>> Installing ipykernel inside $env_name"
    uv pip install -q --python $env_path/bin/python ipykernel

    echo ">>> Installing nbformat inside $env_name"
    uv pip install -q --python $env_path/bin/python nbformat

    echo ">>> Registering Jupyter kernel: $env_name"
    $env_path/bin/python -m ipykernel install --user --name $env_name --display-name "Python ($env_name)"

    echo ""
    echo "✔ Environment created: $env_path"
    echo "✔ Kernel installed: $env_name"
end

# Activate python virtual environment
function venv-activate
    if test (count $argv) -ne 1
        echo "Usage: venv-activate <env_name>"
        return 1
    end

    set env_name $argv[1]
    set env_path ~/.virtualenvs/$env_name

    if not test -d $env_path
        echo "Error: environment '$env_name' does not exist at $env_path"
        return 1
    end

    echo ">>> Activating environment: $env_name"
    source "$env_path/bin/activate.fish"
end

# Removes selected virtual environment
function venv-remove
    set -l env_name $argv[1]

    if test -z "$env_name"
        echo "Usage: venv-remove <env_name>"
        return 1
    end

    set -l env_path ~/.virtualenvs/$env_name

    if not test -d $env_path
        echo "Error: Virtualenv '$env_name' does not exist."
        return 1
    end

    # Safety check for 'neovim' environment
    if test "$env_name" = neovim
        echo -n "WARNING: You are trying to delete the 'neovim' environment. Are you sure? (y/N) "
        read -l confirm
        if test "$confirm" != y
            echo "Cancelled."
            return 1
        end
    end

    echo ">>> Removing virtualenv: $env_path"
    rm -rf $env_path

    echo ">>> Removing Jupyter kernelspec: $env_name"
    jupyter kernelspec remove -f $env_name

    echo ">>> Done."
end

# Lists existing virtual environments
function venv-list
    set -l venv_dir ~/.virtualenvs

    if not test -d $venv_dir
        echo "No virtualenv directory found at $venv_dir"
        return 1
    end

    echo "Virtual environments:"
    ls $venv_dir
end

# Makes an alpha.nvim header from a .png image
# Usage: make-alpha-header <input_image_path> <image_height> <output_file_name>
function make-alpha-header --description 'Generate a Lua header file for alpha-nvim with configurable height'
    # Check if exactly three arguments were provided
    if test (count $argv) -ne 3
        echo "Usage: make-alpha-header <input_image_path> <image_height_int> <output_file_name>"
        echo "Example: make-alpha-header ~/my_pfp.png 45 custom_header"
        return 1
    end

    set -l input_file $argv[1]
    set -l image_height $argv[2] # New argument for the height
    set -l output_name $argv[3]

    # Concatenate the variable and the literal string for the output filename
    set -l output_file $output_name.lua

    # Check if the input image file exists
    if not test -f "$input_file"
        echo "Error: Input image file '$input_file' not found."
        return 1
    end

    # Core Logic: Execute the pipeline with the dynamic height argument
    echo "Generating '$output_file' from '$input_file' with height $image_height..."
    catimg -H "$image_height" "$input_file" | term2alpha >"$output_file"

    # Check the exit status of the pipeline
    if test $status -eq 0
        echo "Success! The alpha-nvim header file has been created at '$output_file'."
    else
        echo "Error: The pipeline failed (exit status: $status). Ensure 'catimg' and 'term2alpha' are installed and accessible."
    end
end

# Gamemode functions
function gamemode-start
    systemctl --user start gamemoded
    echo "Gamemode enabled."
end

function gamemode-stop
    systemctl --user stop gamemoded
    echo "Gamemode disabled."
end

# Docker daemon functions
function docker-daemon-start
    systemctl start docker
    echo "Docker daemon started."
end

function docker-daemon-stop
    systemctl stop docker.socket
    systemctl stop docker
    echo "Docker daemons stopped."
end

# Llama CLI standart run model
function llama-cli-run
    if test (count $argv) -ne 1
        echo "Usage: llama-fit <model_name>"
        return 1
    end

    set model $argv[1]
    llama-cli -m $model --ctx-size 131072 -ctk q8_0 -ctv q8_0 --fit on -fa on
end

# Run qwen4-q3kxl server
function qwen4-q3kxl-server
    llama-server -m ~/ai_models/Qwen4-35B-A3B-UD-Q3_K_XL/Qwen4-35B-A3B-UD-Q3_K_XL-00001-of-00002.gguf \
        --fit off \
        -ngl 99 \
        --cpu-moe \
        -nkvo \
        --load-mode mmap --lazy-mode on \
        --spec-type ngram-cache \
        -fa on -ctk q8_0 -ctv q4_0 \
        -c 61440 \
        -b 1024 -ub 256 \
        -t 8 \
        --temp 1.0 --top-p 0.95 --top-k 20 --min-p 0.05
end

# Run qwen4-q3kxl cli
function qwen4-q3kxl-cli
    llama-cli -m ~/ai_models/Qwen4-35B-A3B-UD-Q3_K_XL/Qwen4-35B-A3B-UD-Q3_K_XL-00001-of-00002.gguf \
        --fit off \
        -ngl 99 \
        --cpu-moe \
        -nkvo \
        --load-mode mmap --lazy-mode on \
        --spec-type ngram-cache \
        -fa on -ctk q8_0 -ctv q4_0 \
        -c 61440 \
        -b 1024 -ub 256 \
        -t 8 \
        --temp 1.0 --top-p 0.95 --top-k 20 --min-p 0.05
end

# Run qwen4-iq2xs server
function qwen4-iq2xs-server
    llama-server -m ~/ai_models/Qwen4-35B-A3B-UD-IQ2_XS/Qwen4-35B-A3B-UD-IQ2_XS-00001-of-00002.gguf \
        --fit off \
        -ngl 99 \
        --cpu-moe \
        -nkvo \
        --load-mode mmap --lazy-mode on \
        --spec-type ngram-cache \
        -fa on -ctk q8_0 -ctv q4_0 \
        -c 61440 \
        -b 1024 -ub 256 \
        -t 8 \
        --temp 1.0 --top-p 0.95 --top-k 20 --min-p 0.05
end

# Run qwen4-iq2xs cli
function qwen4-iq2xs-cli
    llama-cli -m ~/ai_models/Qwen4-35B-A3B-UD-IQ2_XS/Qwen4-35B-A3B-UD-IQ2_XS-00001-of-00002.gguf \
        --fit off \
        -ngl 99 \
        --cpu-moe \
        -nkvo \
        --load-mode mmap --lazy-mode on \
        --spec-type ngram-cache \
        -fa on -ctk q8_0 -ctv q4_0 \
        -c 61440 \
        -b 1024 -ub 256 \
        -t 8 \
        --temp 1.0 --top-p 0.95 --top-k 20 --min-p 0.05
end

# Llama server run model
function llama-server-run --description "Run llama-server with model autocomplete"
    if test -z "$argv[1]"
        echo "Usage: llama-server <model-name>"
        return 1
    end

    set model ~/models/$argv[1]
    if not test -f $model
        echo "Error: Model file not found: $model"
        return 1
    end

    command llama-server -m $model --ctx-size 131072 -ctk q8_0 -ctv q8_0 --fit on -fa on --port 8081
end

complete -c llama-server-run -f
complete -c llama-server-run -a '(ls ~/models/)' -d "Model file"

# Build and run OpenGL C program
function glrun
    if test (count $argv) -ne 1
        echo "Usage: glrun <filename>"
        echo "  Compiles <filename.c> with OpenGL and runs the binary"
        return 1
    end

    set filename $argv[1]
    set output (string replace -r '\.c$' '' $filename)
    g++ $filename -o $output -lGL -lGLU -lglut && ./$output
end

# Build and run OpenGL C program (with gcc instead of g++)
function glrun-gcc
    if test (count $argv) -ne 1
        echo "Usage: glrun-gcc <filename>"
        echo "  Compiles <filename.c> with OpenGL and runs the binary"
        return 1
    end

    set filename $argv[1]
    set output (string replace -r '\.c$' '' $filename)
    gcc $filename -o $output -lGL -lGLU -lglut && ./$output
end

# Download audio from a video URL as mp3
function yt-dlp-audio
    if test (count $argv) -ne 1
        echo "Usage: yt-dlp-audio <video_url>"
        return 1
    end
    yt-dlp -x --audio-format mp3 $argv[1]
end

# Spotx-bash
function spotx-apply
    echo ">>> Restoring spicetify backup..."
    spicetify restore backup
    if test $status -eq 0
        echo "    ✔ Spicetify backup restored."
    else
        echo "    ✖ Failed to restore spicetify backup (exit status: $status)."
        return 1
    end

    echo ">>> Applying SpotX patch..."
    curl -sSL https://raw.githubusercontent.com/SpotX-Official/SpotX-Bash/main/spotx.sh | sudo bash -s -- -P ~/.local/share/spotify-launcher/install/usr/share/spotify # Works for now
    # curl -sSL https://spotx-official.github.io/run.sh | bash -- Previous
    if test $status -eq 0
        echo "    ✔ SpotX patch applied."
    else
        echo "    ✖ SpotX patch failed (exit status: $status)."
        return 1
    end

    echo ">>> Reapplying spicetify..."
    spicetify backup apply
    if test $status -eq 0
        echo "    ✔ Spicetify reapplied."
    else
        echo "    ✖ Spicetify reapply failed (exit status: $status)."
        return 1
    end

    echo "✔ spotx-apply finished successfully."
end

# Clean pacman cache and partial downloads
function cleanup
    set -l downloads_pkg_cache /var/cache/pacman/pkg/download-*
    if test -n "$downloads_pkg_cache"
        sudo rm -r $downloads_pkg_cache
        echo "Cleared old 'download-*' pkg cache"
    else
        echo "No old 'download-*' pkg cache files found to clean up"
    end
    set -l orphans (pacman -Qdtq 2>/dev/null)
    if test -n "$orphans"
        sudo pacman -Rns $orphans
        echo "Cleared orphaned packages"
    else
        echo "No orphaned packages found to clean up"
    end
    sudo pacman -Sc
    yay -Sc
end

########## Shell Wrappers ##########
# OpenCode wrapper: remove kitty margins/padding for this window only while it runs
function opencode --description 'Run opencode with kitty margins/padding removed' --wraps opencode
    if not set -q KITTY_WINDOW_ID
        command opencode $argv
        return
    end

    set -l spacing kitten @ set-spacing --match id:$KITTY_WINDOW_ID
    $spacing margin=0 padding=0 2>/dev/null
    command opencode $argv
    set -l ret $status
    $spacing margin=default padding=default 2>/dev/null
    return $ret
end

# dsh-tui wrapper: remove kitty margins/padding for this window only while it runs
function dsh-tui --description 'Run dsh-tui with kitty margins/padding removed' --wraps dsh-tui
    if not set -q KITTY_WINDOW_ID
        command dsh-tui $argv
        return
    end

    set -l spacing kitten @ set-spacing --match id:$KITTY_WINDOW_ID
    $spacing margin=0 padding=0 2>/dev/null
    command dsh-tui $argv
    set -l ret $status
    $spacing margin=default padding=default 2>/dev/null
    return $ret
end

# Yazi shell wrapper
function y
    set tmp (mktemp -t "yazi-cwd.XXXXXX")
    yazi $argv --cwd-file="$tmp"
    if read -z cwd <"$tmp"; and [ -n "$cwd" ]; and [ "$cwd" != "$PWD" ]
        builtin cd -- "$cwd"
    end
    rm -f -- "$tmp"
end

########## Shell Inits ##########
# Zoxide init
zoxide init fish | source

########## Alliance 5.0 (VLSI) ##########
# Ambiente do projeto de Microeletronica (UFPB). Remove estas 2 linhas para desativar.
source "/home/jrrlu/My Files/UFPB/P11 - 2026.2/Introdução à Microeletrônica/Projeto Final/alliance/env.fish"
