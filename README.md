# Screamy Bird

A Flappy Bird-style game where **your voice flies the bird**. No tapping: talk, hum or shout to climb, go quiet to fall, and weave through the pipes.

Built with **Godot 4** and GDScript. Runs on Windows, Android and in the browser.

<p align="center">
  <img src="Screenshot1.png" alt="Screamy Bird Gameplay" width="100%">
</p>

<p align="center">
  <img src="Screenshot2.png" alt="Screamy Bird Gameplay" width="100%">
</p>

## Play

- **Browser:** [libraakaja.github.io/Screamy-Bird](https://libraakaja.github.io/Screamy-Bird/)
- **Windows:** download `ScreamyBird-Windows.zip` from the [latest release](../../releases/latest), unzip it and run `ScreamyBird.exe`
- **Android:** download the `.apk` from the [latest release](../../releases/latest) and install it (Android 10 or newer)

The game needs a **microphone**. Headphones are recommended, because sound effects played through speakers can be picked up by the mic and push the bird around.

### Install notes

- **Browser:** click the page once, then allow the microphone when your browser asks.
- **Windows:** if SmartScreen shows "Windows protected your PC", click **More info**, then **Run anyway**. The app is not code-signed.
- **Android:** allow "Install unknown apps" for your browser or file manager, then allow the microphone when the game asks. The APK is debug-signed, so it is not on the Play Store.

## How to play

1. Make a sound to start.
2. A **quiet** voice makes the bird sink, a **medium** voice makes it hover, and a **loud** voice makes it climb.
3. Fly through the gaps between the pipes. Each pair scores one point.
4. After a crash, shout (or tap the screen) to play again.

The bar at the bottom of the screen shows how loud the game thinks you are. About half full means hover.

## How it works

- The game reads raw samples from the microphone with `AudioServer.get_input_frames()` and takes the peak amplitude of each frame.
- The peak is converted to decibels and mapped to a loudness value between 0 and 1.
- Loudness sets the bird's **target vertical speed**, from falling at silence to climbing at full volume. The bird speeds up quickly when you get louder and slows more gently when you go quiet, so short pauses between syllables do not drop it.
- Pipes are spawned by a timer. The gap between them shrinks from 1.8 s to 1.2 s as the score approaches 27, then stays constant.
- On tall phone screens the game extends its height to fill the display, and the pipes stretch to reach the screen edges.
- The best score is saved locally (`user://highscore.cfg`).

## Tuning the microphone

Every microphone is different. If the bird feels too sensitive or too sluggish, open `godot-android/Bird.gd` and adjust:

```gdscript
var db_quiet := -70.0   # at or below this = silence
var db_loud := -25.0    # at or above this = full climb
```

Raise `db_loud` if the volume bar is always full. Lower it (for example to `-35`) if the bar barely moves.

## Project structure

```
Screamy-Bird/
├── godot-android/     Godot project (scenes, scripts, art, sounds)
├── screamy-bird-web/  Exported web build served by GitHub Pages
├── index.html         Redirects to the web build
└── README.md
```

## Building from source

1. Install [Godot 4.7](https://godotengine.org/) (the standard version, no C# needed).
2. Open `godot-android/project.godot` in Godot.
3. Press **F5** to run, or use **Project > Export** for Windows, Web or Android.

Exports need the matching export templates (**Editor > Manage Export Templates**). Android also needs the Android SDK and a JDK, set in **Editor > Editor Settings > Export > Android**.

## Credits

- Built with [Godot Engine](https://godotengine.org/).
- Font: [Lilita One](https://fonts.google.com/specimen/Lilita+One) by Juan Montoreano, licensed under the SIL Open Font License.
- Sound effects made with jsfxr.
- Bird and pipe artwork drawn in ibisPaint.
