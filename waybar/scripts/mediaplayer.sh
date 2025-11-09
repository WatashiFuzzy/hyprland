#!/usr/bin/env bash

##################################################
# Waybar Media Player Script
# Hiển thị nhạc đang nghe từ tất cả sources
# Support: Spotify, Chrome, Firefox, etc.
##################################################

# Get active player (prioritize Spotify)
get_player() {
    # Try to find active player, prefer spotify
    for player in spotify chromium firefox brave; do
        if playerctl -p "$player" status 2>/dev/null | grep -q "Playing\|Paused"; then
            echo "$player"
            return
        fi
    done
    # Fallback to any player
    playerctl -l 2>/dev/null | head -n1
}

# Get player status
get_status() {
    local player=$(get_player)
    if [ -n "$player" ]; then
        playerctl -p "$player" status 2>/dev/null || echo "Stopped"
    else
        echo "Stopped"
    fi
}

# Get metadata
get_metadata() {
    local status=$(get_status)
    
    if [ "$status" = "Stopped" ] || [ -z "$status" ]; then
        echo '{"text": "No media playing", "class": "stopped", "tooltip": "No active media player"}'
        exit 0
    fi
    
    # Get song info
    local artist=$(playerctl metadata artist 2>/dev/null || echo "Unknown Artist")
    local title=$(playerctl metadata title 2>/dev/null || echo "Unknown Title")
    local album=$(playerctl metadata album 2>/dev/null || echo "Unknown Album")
    local player=$(playerctl metadata --format "{{playerName}}" 2>/dev/null || echo "Unknown")
    
    # Get position and length
    local position=$(playerctl position 2>/dev/null || echo "0")
    local length=$(playerctl metadata mpris:length 2>/dev/null || echo "0")
    
    # Convert microseconds to seconds
    length=$((length / 1000000))
    position=$(printf "%.0f" "$position")
    
    # Format time
    format_time() {
        local total_seconds=$1
        local minutes=$((total_seconds / 60))
        local seconds=$((total_seconds % 60))
        printf "%d:%02d" $minutes $seconds
    }
    
    local pos_formatted=$(format_time $position)
    local len_formatted=$(format_time $length)
    
    # Truncate long text
    if [ ${#title} -gt 30 ]; then
        title="${title:0:27}..."
    fi
    if [ ${#artist} -gt 25 ]; then
        artist="${artist:0:22}..."
    fi
    
    # Create display text
    local display_text="$title - $artist"
    
    # Create tooltip with controls
    local tooltip="<big><b>$title</b></big>\n"
    tooltip+="<i>by $artist</i>\n"
    tooltip+="<small>from <i>$album</i></small>\n\n"
    tooltip+="<span font='12'>$pos_formatted / $len_formatted</span>\n\n"
    tooltip+="<b>Controls:</b>\n"
    tooltip+="• <b>Click</b>: Play/Pause\n"
    tooltip+="• <b>Right Click</b>: Next track\n"
    tooltip+="• <b>Middle Click</b>: Previous track\n"
    tooltip+="• <b>Scroll</b>: Seek ±5s\n\n"
    tooltip+="<small>Playing from: <i>$player</i></small>"
    
    # Determine CSS class
    local css_class="playing"
    if [ "$status" = "Paused" ]; then
        css_class="paused"
    fi
    
    # Output JSON
    echo "{\"text\": \"$display_text\", \"class\": \"$css_class\", \"tooltip\": \"$tooltip\", \"alt\": \"$status\"}"
}

# Main
get_metadata
