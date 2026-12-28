# macOS-only aliases
[[ "$(uname)" != "Darwin" ]] && return

alias update='brew update && brew upgrade'
alias awake='caffeinate -dimsu'  # keep the Mac awake until Ctrl-C
alias flushdns='sudo dscacheutil -flushcache; sudo killall -HUP mDNSResponder'
