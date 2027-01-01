# Testing on a real Android phone

Needs a phone with USB debugging on, `adb`, Chrome on the phone, godot 4.7 and its web export
templates. Nothing here touches the live site. Only test and report: do not change or commit files.

1. Build and serve the game on the computer:

       tools/web/build.sh /tmp/raw
       python3 -I tools/web/pack.py /tmp/raw /tmp/site 2.2.0
       python3 -m http.server 8060 --bind 127.0.0.1 --directory /tmp/site

2. Connect the phone. `adb devices` must say `device`; if it says `unauthorized`, accept the question
   on the phone's screen. Then:

       adb reverse tcp:8060 tcp:8060
       adb forward tcp:9222 localabstract:chrome_devtools_remote
       adb shell am start -a android.intent.action.VIEW -d "http://localhost:8060/?tour" com.android.chrome

   The console is readable through http://localhost:9222/json, or chrome://inspect on the computer.

3. Speed. Hold the phone sideways and press Play. The game visits the menu, the start, the bunker, twelve
   places and a night fight by itself, about three minutes, and prints 16 `TOUR` lines to the
   console, then `TOUR done`. Take a screenshot at each place (`adb exec-out screencap -p > name.png`).
   During it, note memory with `adb shell dumpsys meminfo com.android.chrome` and heat with
   `adb shell dumpsys battery`.

4. Touch. Open `http://localhost:8060/` without `?tour`, start a new game and play the first mission.
   Check moving, looking, attack, jump, sprint, crouch, the bag, the "more" button, Jones's dialogue,
   turning the phone upright and back, and leaving Chrome and returning.

5. Report: phone model, Android and Chrome versions; seconds from pressing Play to the menu; every
   `TOUR` line; highest memory; every console error or warning; anything that did not work by touch;
   the screenshots.

6. Clean up: `adb reverse --remove tcp:8060`, `adb forward --remove tcp:9222`.
