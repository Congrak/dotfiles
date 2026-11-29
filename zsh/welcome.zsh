# RACZ - Terminal welcome
# Adapts to the size of the window, and draws itself again when Hyprland
# resizes it, until the first command is run.

[[ -o interactive && -t 1 && $TERM != dumb ]] || return 0

zmodload zsh/datetime zsh/system
autoload -Uz add-zsh-hook

typeset -g  _RACZ_FRAMES=$HOME/Pictures/Pingu-Sequence
typeset -gi _RACZ_MIN_COLS=58      # narrower than this: image on top
typeset -gi _RACZ_INFO_ROWS=8      # title, lines and data, without the quote
typeset -g  _RACZ_DEBOUNCE=0.12
typeset -g  _racz_active=1 _racz_drawn=0 _racz_public_ip='…'
typeset -g  _racz_pipe_fd='' _racz_ip_fd=''
typeset -gi _racz_resizes=0
typeset -g  _racz_frame _racz_quote _racz_uptime _racz_disk _racz_ram _racz_local_ip

typeset -ga _RACZ_QUOTES=(
    "you have power over your mind, not outside events - Marco Aurelio"
    "waste no more time arguing what a good man should be, be one - Marco Aurelio"
    "the impediment to action advances action, what stands in the way becomes the way - Marco Aurelio"
    "you could leave life right now, let that determine what you do and say and think - Marco Aurelio"
    "how much more grievous are the consequences of anger than the causes of it - Marco Aurelio"
    "it's not what happens to you, but how you react to it that matters - Epicteto"
    "no man is free who is not master of himself - Epicteto"
    "wealth consists not in having great possessions, but in having few wants - Epicteto"
    "first say to yourself what you would be, then do what you have to do - Epicteto"
    "he is a wise man who does not grieve for the things which he has not, but rejoices for those which he has - Epicteto"
    "we suffer more often in imagination than in reality - Séneca"
    "difficulties strengthen the mind as labor does the body - Séneca"
    "every new beginning comes from some other beginning's end - Séneca"
    "luck is what happens when preparation meets opportunity - Séneca"
    "if a man knows not to which port he sails, no wind is favorable - Séneca"
    "the whole future lies in uncertainty, live immediately - Séneca"
    "he who fears death will never do anything worthy of a man who is alive - Séneca"
    "man conquers the world by conquering himself - Zenón de Citio"
    "well-being is realized by small steps, but is truly no small thing - Zenón de Citio"
    "the soul becomes dyed with the color of its thoughts - Marco Aurelio"
)

# ------------------------------------------------------------------ data
# Read once, so drawing again is instant and the quote does not change.
_racz_collect() {
    local -a frames=($_RACZ_FRAMES/*.png(N))
    (( $#frames )) && _racz_frame=$frames[RANDOM%$#frames+1]
    _racz_quote="\"$_RACZ_QUOTES[RANDOM%$#_RACZ_QUOTES+1]\""
    _racz_uptime=${"$(uptime -p 2>/dev/null)"#up }
    _racz_disk=$(df -h / | awk 'NR==2 {print $4 " / " $2}')
    _racz_ram=$(free -h --si | awk '/^Mem:/ {print $3 " / " $2}')
    _racz_local_ip=$(ip route get 1.1.1.1 2>/dev/null | awk '{print $7; exit}')
    : ${_racz_local_ip:=offline}
}

# In the background: the network must never hold the terminal.
_racz_request_ip() {
    exec {_racz_ip_fd}< <(curl -s -4 --max-time 4 ifconfig.me 2>/dev/null; print)
    zle -Fw $_racz_ip_fd _racz_on_ip
}

_racz_on_ip() {
    local fd=$1 line=''
    IFS= read -r -u $fd line
    zle -F $fd
    exec {fd}<&-
    _racz_ip_fd=''
    # only accept an address, not an error page
    [[ $line == <0-255>.<0-255>.<0-255>.<0-255> ]] || line='unavailable'
    _racz_public_ip=$line
    _racz_redraw
}

# ------------------------------------------------------------------ drawing
_racz_at() { printf '\e[%d;%dH' $(( $1 + 1 )) $(( $2 + 1 )) }

_racz_draw() {
    local orange=$'\e[38;5;208m' grey=$'\e[38;5;250m' reset=$'\e[0m' dim=$'\e[38;5;242m\e[3m'
    local -i cols=$COLUMNS rows=$LINES
    local -i img_rows=0 img_cols=0 img_x=0 img_y=0 text_x=1 text_y=1 wide=0

    local has_image=0
    [[ -n $_racz_frame && -n $KITTY_WINDOW_ID ]] && (( $+commands[kitten] )) && has_image=1

    if (( has_image )); then
        if (( cols >= _RACZ_MIN_COLS )); then
            # beside the text: up to a third of the width. A cell is twice as
            # tall as wide, so half the rows keep the picture square.
            wide=1
            img_rows=$(( cols / 6 ))
            # grows with the height too, without filling the window
            local -i most=$(( rows * 2 / 5 ))
            (( most < 12 )) && most=12
            (( most > 20 )) && most=20
            (( img_rows > most )) && img_rows=$most
            (( img_rows > rows - 3 )) && img_rows=$(( rows - 3 ))
            (( img_rows < 5 )) && img_rows=0
        else
            # above the text, only when both fit
            img_rows=$(( rows - _RACZ_INFO_ROWS - 7 ))
            (( img_rows > 10 )) && img_rows=10
            (( img_rows > cols / 2 )) && img_rows=$(( cols / 2 ))
            (( img_rows < 5 )) && img_rows=0
        fi
        img_cols=$(( img_rows * 2 ))
    fi

    if (( img_rows )); then
        if (( wide )); then text_x=$(( img_cols + 2 ))
        else img_x=$(( (cols - img_cols) / 2 )) text_y=$(( img_rows ))
        fi
    fi

    local -i width=$(( cols - text_x - 1 ))
    (( width < 8 )) && width=8
    (( width > 60 )) && width=60
    local -i rule=$(( width < 30 ? width : 30 ))

    local greeting='Good night'
    local -i hour=$(( 10#$(strftime %H $EPOCHSECONDS) ))
    (( hour < 19 )) && greeting='Good afternoon'
    (( hour < 12 )) && greeting='Good morning'

    local line=$dim${(l:rule::─:)}$reset
    local title="RACZ · "
    local -a text=(
        "${orange}${title[1,width]}${grey}${${:-$greeting, $USERNAME}[1,width-$#title]}${reset}"
        $line
    )
    local label value
    for label value in \
        uptime "$_racz_uptime" \
        disk "$_racz_disk" \
        'local ip' "$_racz_local_ip" \
        'public ip' "$_racz_public_ip" \
        ram "$_racz_ram"
    do
        text+=("${grey}${label} ${reset}${value[1,width-$#label-1]}")
    done
    text+=($line)

    local part
    for part in ${(f)"$(print -r -- $_racz_quote | fold -s -w $width)"}; do
        text+=("$dim$part$reset")
    done

    # what does not fit is left out, keeping a row for the prompt
    local -i room=$(( rows - text_y - 2 ))
    (( room < 1 )) && room=1
    (( $#text > room )) && text=(${text[1,room]})

    # beside a taller picture, the text is centered on it
    if (( wide && img_rows > $#text + 1 )); then
        text_y=$(( (img_rows - $#text) / 2 ))
    elif (( wide && img_rows )); then
        img_y=$(( (text_y + $#text - img_rows) / 2 ))
        (( img_y < 0 )) && img_y=0
    fi

    # no wrapping while drawing: long lines are cut instead of breaking it
    printf '\e[?7l\e_Ga=d,d=A,q=2\e\\\e[H\e[2J'

    if (( img_rows )); then
        kitten icat --stdin=no --transfer-mode=file --scale-up --align left \
            --place ${img_cols}x${img_rows}@${img_x}x${img_y} $_racz_frame 2>/dev/null </dev/null
    fi

    local -i y=$text_y
    for part in "${text[@]}"; do
        _racz_at $y $text_x
        print -rn -- "$part"
        (( ++y ))
    done

    local -i bottom=$y
    (( img_y + img_rows > bottom )) && bottom=$(( img_y + img_rows ))
    (( ++bottom ))

    (( bottom > rows - 2 )) && bottom=$(( rows - 2 ))
    _racz_at $bottom 0
    printf '\e[?7h'
    _racz_drawn=1
}

# ------------------------------------------------------------------ redraw
_racz_redraw() {
    (( _racz_active )) || return 0
    zle -I
    _racz_draw
    zle reset-prompt
}

# zsh does not notice a descriptor added inside a trap until a key is pressed,
# so this pipe is being watched from the beginning.
_racz_open_pipe() {
    local fifo=${XDG_RUNTIME_DIR:-/tmp}/racz-welcome.$$
    mkfifo -m 600 $fifo 2>/dev/null || return 1
    sysopen -rw -o cloexec -u _racz_pipe_fd $fifo
    rm -f $fifo
    [[ -n $_racz_pipe_fd ]] && zle -Fw $_racz_pipe_fd _racz_on_resize
}

# Hyprland animates a resize: only the last of a series is drawn.
TRAPWINCH() {
    (( _racz_active && _racz_drawn )) || return 0
    [[ -n $_racz_pipe_fd ]] || return 0
    (( ++_racz_resizes ))
    ( sleep $_RACZ_DEBOUNCE; print -u $_racz_pipe_fd $_racz_resizes ) &!
}

_racz_on_resize() {
    local number
    IFS= read -r -u $1 number
    [[ $number == $_racz_resizes ]] && _racz_redraw
}

zle -N _racz_on_ip
zle -N _racz_on_resize

# The first prompt: the window already has its size by now.
_racz_start() {
    add-zsh-hook -d precmd _racz_start
    _racz_collect
    _racz_draw
    _racz_open_pipe
    _racz_request_ip
}

# From the first command on, the screen belongs to the user.
_racz_stop() {
    add-zsh-hook -d preexec _racz_stop
    _racz_active=0
    local fd
    for fd in $_racz_pipe_fd $_racz_ip_fd; do
        zle -F $fd 2>/dev/null
        exec {fd}<&-
    done
    _racz_pipe_fd='' _racz_ip_fd=''
    unfunction TRAPWINCH 2>/dev/null
}

add-zsh-hook precmd _racz_start
add-zsh-hook preexec _racz_stop
