#!/bin/bash
set -euo pipefail
shopt -s failglob inherit_errexit

source "$HOME/.local/share/ha-token"

if pgrep -f 'fix_headphones.bash' &> /dev/null; then
    echo -n '[\?color=plum&show Fixing headphones…]'
    exit 0
fi

get_ha_battery() {
    local ENTITY_ID="$1"
    local VALUE

    if ! VALUE="$(
        curl --fail --silent \
            --max-time 5 \
            --header "Authorization: Bearer ${HASS_TOKEN}" \
            "http://${HASS_SERVER}/api/states/${ENTITY_ID}" |
            jq -er '.state' 2>/dev/null
    )"; then
        return
    fi

    echo -n "$VALUE"
}

get_disconnected_battery() {
    CASE="$(get_ha_battery sensor.pixel_buds_case_battery_last)"
    CASE_CHARGING="$(get_ha_battery binary_sensor.pixel_buds_case_charging_last)"
}

get_connected_battery() {
    local BATTERY_INFO

    CASE_CHARGING="$(get_ha_battery binary_sensor.pixel_buds_case_charging_last)"

    if ! BATTERY_INFO="$(pbpctrl show battery)"; then
        LEFT="$(get_ha_battery sensor.pixel_buds_left_battery_last)"
        CASE="$(get_ha_battery sensor.pixel_buds_case_battery_last)"
        RIGHT="$(get_ha_battery sensor.pixel_buds_right_battery_last)"
    else
        LEFT="$(grep "left bud:" <<< "$BATTERY_INFO" | grep -o '[0-9]*')"

        if ! CASE="$(grep "case:" <<< "$BATTERY_INFO" | grep -o '[0-9]*')" || [[ -z "${CASE}" ]]; then
            CASE="$(get_ha_battery sensor.pixel_buds_case_battery_last)"
        fi

        RIGHT="$(grep "right bud:" <<< "$BATTERY_INFO" | grep -o '[0-9]*')"
    fi
}

format_battery() {
    local LABEL="$1"
    local VALUE="$2"

    if [[ "$LABEL" = C && "$CASE_CHARGING" = on ]]; then
        echo -n "[\?color=lightblue&show ${LABEL}: ${VALUE}% 🗲]"
    else
        echo -n "[\?color=lightblue&show ${LABEL}: ${VALUE}%]"
    fi
}

add_battery_label() {
    local LABEL="$1"
    local VALUE="$2"

    if [[ -n "$VALUE" ]]; then
        BATTERY_LABELS+=("$LABEL")
        BATTERY_VALUES["$LABEL"]="$VALUE"
    fi
}

declare -A BATTERY_VALUES
BATTERY_LABELS=()

if ! bluetoothctl devices Connected | grep 'Pixel Buds Pro' &> /dev/null; then
    CONNECTED=0
    get_disconnected_battery
    if [[ "$CASE_CHARGING" = on || "$CASE" -le 50 ]]; then
        add_battery_label C "$CASE"
    fi
else
    CONNECTED=1
    get_connected_battery
    add_battery_label L "$LEFT"
    add_battery_label C "$CASE"
    add_battery_label R "$RIGHT"
fi

OUTPUT_PARTS=()
for LABEL in "${BATTERY_LABELS[@]}"; do
    OUTPUT_PARTS+=("$(format_battery "$LABEL" "${BATTERY_VALUES[$LABEL]}")")
done

if [[ "$CONNECTED" -eq 1 ]]; then
    if ANC="$(pbpctrl get anc)" && [[ "$ANC" = active ]]; then
        OUTPUT_PARTS+=("[\?color=lightblue&show 🔕]")
    fi
    pactl list | grep -F 'High Fidelity Playback (A2DP Sink,' &> /dev/null || OUTPUT_PARTS+=("[\?color=salmon&show A2DP unavailable!]")
fi

OUTPUT="${OUTPUT_PARTS[*]}"

echo -n "$OUTPUT"
