#!/bin/bash
set -euo pipefail
shopt -s failglob inherit_errexit

PASTAS='🤔	thinking
😭	tears
😂	joy
😆	xd
😁	:DD/grin
😬	oof/popofka
👌	ok_hand
🤞	fingers_crossed
👍	thumbs_up
😀	:D
😩	weary
😘	kiss/:*
😋	lick/tongue/yum
👅	tongue
🥰	loved
😠	angery
😡	angery2
🤬	angery3
🙏	pray/dorime
🙌	highfive
🙌	hands
🤌	italy
🤣	rofl
😴	sleepy
🥲	happy/tear/smile/smiling/crying
🤤	spit/saliva/drooling
😇	holy/halo
😲	wow
🔫	gun/pistol
🤝	handshake/shaking_hands
🎉	party
🥳	party
❤	heart
💔	broken_heart
💸	cash/money/flying
🤑	money/face
😱	fear/scared
🤦	facepalm
😍	heart_eyes
🤩	star_eyes
🙄	up_eyes/rolling_eyes
🍆	eggplant
🚀	rocket
🐷	pig/prase
🗾	japan
🥹	watery_eyes
💦	sweat/drops
🍞	toust/toast/bread
🫣	hidden/hands
🍄🍄‍🟫	mushroom/houby/houba
😎	sunglasses
😏	smirk/lewd/smug
😒	annoyed/unamused
😳	oops/blush/embarrassed
💀	death/skull
🗿	moai
✌️	peace
✅	checkmark
🦎	lizard
🦫	beaver
🪵	chopped_wood_logs
🌃	night
𝓰𝓸𝓽𝓸	goto
⚡	lightning
cơm	com/rice
🔥	lit/fire
❄️	snowflake
💥	boom
💎	diamond
🤫	shhhh
🤡	clown
🦆	duck/kachna
👀	eyes
💪	strong/arm/flex
👊	fist
🔪	knife
📉	not_stonks
🔨	hammer
🙄	roll
😤	smoke/exhale
😅	sweat
🥵	sweat/hot/vedro
🏍️	motorcycle/bike
🏎️	car/f1/formule/formula
💤	zzz/sleep
🥶	freezing/cold
💯	hundred/100
🤘	rock
🦢	honk/goose
🤮	puke
🥀	fih
😈	devil
¯\_(ツ)_/¯	shrug
( ͡° ͜ʖ ͡°)	lenny
🧐	monocle/detective
🥴	confused
🤓	nerd/data
™	tm
🟢	green_circle
🍣	sushi
I'\''d just like to interject for a moment. What you'\''re referring to as Linux, is in fact, GNU/Linux, or as I'\''ve recently taken to calling it, GNU plus Linux. Linux is not an operating system unto itself, but rather another free component of a fully functioning GNU system made useful by the GNU corelibs, shell utilities and vital system components comprising a full OS as defined by POSIX.	linux/interject
🆎	ab
🅱️	b'

ORIG_WINDOW="$(xprop -root _NET_ACTIVE_WINDOW | cut -d' ' -f5)"

SELECTED_PASTA="$(rofi -dmenu -p "> " -sort -matching fuzzy -scroll-method 1 <<< "$PASTAS")"
RES="$(cut -f1 <<< "$SELECTED_PASTA")"

# I have no idea why this doesn't work without nohup, when this script gets run by i3, but OK
if [[ -n "$RES" ]]; then
    printf "%s" "$RES" | nohup xclip -se c &> /dev/null
    # Wait for focus switch back to the window I was using
    for _ in {1..20}; do
        CURRENT="$(xprop -root _NET_ACTIVE_WINDOW | cut -d' ' -f5)"
        if [[ "$CURRENT" == "$ORIG_WINDOW" ]]; then
            break
        fi
        sleep 0.05
    done
    xvkbd -text '\CV'
fi
