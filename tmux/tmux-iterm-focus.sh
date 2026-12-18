#!/bin/sh

# Toggle iTerm2 side margins between the default and ones leaving the content
# `focus_width` wide. One osascript talking straight to iTerm2, for speed.

# (In points.)
default_margin=5
focus_width=928  # 92 columns with the current font.

# (A function, as macOS's Bash can't parse apostrophes in a heredoc inside $().)
toggle() {
    osascript 2>&1 << EOF
tell application id "com.googlecode.iterm2" to set {x1, y1, x2, y2} to bounds of current window

if (do shell script "defaults read com.googlecode.iterm2 TerminalMargin 2> /dev/null || true") is "$default_margin" then
    -- The toggle detects the mode from the margin.
    set margin to ((x2 - x1) - $focus_width) div 2
    if margin <= $default_margin then return "The iTerm2 window is too narrow for focus mode"
else
    set margin to $default_margin
end if

-- Stop the status bar background from spanning the wide margins.
set prefs to "defaults write com.googlecode.iterm2 "
do shell script prefs & "TerminalMargin -int " & margin & "; " & prefs & "ExtendBackgroundColorIntoMargins -bool " & (margin = $default_margin)

-- Nudge the width to make iTerm2 recompute its grid with the new margin.
tell application id "com.googlecode.iterm2"
    tell current window
        set bounds to {x1, y1, x2 - 1, y2}
        set bounds to {x1, y1, x2, y2}
    end tell
end tell
return ""
EOF
}

message=$(toggle)

# (No error exit, as tmux would show the exit status over the message.)
if [ -n "$message" ]; then
    tmux display-message "$message"
fi
