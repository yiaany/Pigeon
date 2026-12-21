<div align="center">
  <br>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/media/wordmark-light.svg">
    <img src="Sources/Assets.xcassets/Wordmark.imageset/Wordmark.svg" width="262" alt="Pigeon">
  </picture>
  <h3>Hold a key. Speak. Let go to write.</h3>
  <p>Local dictation for Mac, powered by <a href="https://huggingface.co/Reson8/Rumble-2-Flash">Reson8’s Rumble 2 Flash</a>.<br>Once the model is on your Mac, you can dictate offline.</p>
  <p>
    <img src="docs/media/mac.svg" alt="macOS 15+" height="30">
    <img src="docs/media/chip.svg" alt="Apple silicon" height="30">
    <img src="docs/media/voice.svg" alt="On-device ASR" height="30">
    <a href="LICENSE"><img src="docs/media/license.svg" alt="Apache 2.0 license" height="30"></a>
  </p>
  <p><a href="https://github.com/yiaany/Pigeon/releases"><b>Releases</b></a>　·　<a href="#first-dictation">Get started</a>　·　<a href="#performance">Benchmarks</a>　·　<a href="CONTRIBUTING.md">Contribute</a></p>
  <br>
  <img src="docs/media/pigeon.png" alt="Pigeon in dark mode showing English and Russian dictations, a shortcut and word counts" width="940">
</div>

## First dictation

1. Open the disk image from [Releases](https://github.com/yiaany/Pigeon/releases) and drag Pigeon into Applications. For development builds, follow the [source build guide](CONTRIBUTING.md#build-on-a-mac).
2. Open Pigeon, choose **Download model** and allow **Microphone** for recording and **Accessibility** for shortcuts and insertion.
3. Put the cursor in Notes, hold **fn**, say a sentence and release. Try tapping **fn** once to keep recording hands-free.

<div align="center">

| What you want to do | Default shortcut |
| :--- | :--- |
| Talk while holding a key | Hold <kbd>fn</kbd> |
| Start or finish hands-free dictation | Tap <kbd>fn</kbd> |
| Cancel and keep a six-second undo window | <kbd>Esc</kbd> |
| Paste the last saved dictation again | <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>V</kbd> |
| Open Settings | <kbd>⌘</kbd> <kbd>,</kbd> |

</div>

<details>
<summary><b>Make the shortcuts yours</b></summary>

In Settings, click the pencil next to either action. Hold the keys together, then let go to save. Press Esc to cancel. If macOS already uses the Globe key, try Right Option or a combination you rarely type.

For a chord like A + S, press the keys within 200 ms of each other. Press modifiers first. A single letter assigned globally stops typing that letter while Pigeon is running. Pigeon asks before saving that choice.

<p align="center"><img src="docs/media/settings.png" width="760" alt="Separate recording and paste shortcuts, automatic update checks, bar placement and sound preferences"></p>
</details>

## A few things to try

**Switch languages mid-sentence.** Say “Пожалуйста, открой SwiftUI и проверь настройки приложения.” Add `SwiftUI` to Dictionary with `Swift UI` under **Heard as** to keep the spelling consistent.

**Change your mind about a sentence.** In Style, choose whether to keep fillers and repeated words. Turn on digits if you want “three copies” to come out as “3 copies”.

**Move between apps.** Dictate a reply in Mail, then paste it into a note with **⌃⌥V**. The shortcut uses your newest saved transcript even if History is filtered. Deleting that entry makes the previous one the newest.

**Keep the cursor in sight.** Drag the recording bar to the left, right or bottom edge. Pigeon remembers its position. Start and stop sounds are optional.

<details>
<summary><b>What stays on my Mac?</b></summary>

Pigeon processes audio in memory and keeps transcripts, word counts and dictionary entries in a local database. You can delete individual transcripts or clear History. If focus changes before insertion, recover the text from History.

To help with identifiers, Pigeon can read up to 240 characters before the cursor in supported fields. It skips recognized secure fields. Insertion temporarily uses the macOS clipboard and attempts to restore its previous contents. Clipboard managers may retain pasted text.

The initial model download contacts Hugging Face. Automatic checks contact GitHub for a signed update feed about once an hour while Pigeon is running. Turn them off in Settings or use **Check for Updates** from the menu.

</details>

<h2 align="center" id="performance">Performance</h2>

<p align="center">
  <img src="docs/media/benchmarks.svg" width="880" alt="M5 MacBook Air, 16 GB. Median release-to-save latency 127, 199 and 206 ms for three clip lengths. Peak memory 1,120 MiB.">
</p>

<details>
<summary><b>See the measurements and their limits</b></summary>

We ran 100 sequential dictations in an isolated optimized build on a **MacBook Air with Apple M5 and 16 GB of unified memory**. The model stayed loaded throughout. All 100 reached a temporary History database.

| Synthetic clip | Runs | Median | 95th percentile |
| :--- | ---: | ---: | ---: |
| Russian · 1.45 s | 50 | 127 ms | 158 ms |
| Russian + English · 4.29 s | 25 | 199 ms | 219 ms |
| Russian · 5.19 s | 25 | 206 ms | 261 ms |

The clock started at a simulated hotkey release and stopped after the transcript reached History. Ten short clips played at real-time speed, with a median of 126 ms. The rest were fed faster than real time. Microphone latency, physical keyboard events and insertion into a second app were outside the measurement.

| Process footprint | Earlier build | Optimized build |
| :--- | ---: | ---: |
| Before loading the model | 32 MiB | 31 MiB |
| Idle with model loaded | 778 MiB | 769 MiB |
| Median during the run | 903 MiB | 910 MiB |
| Peak during the run | 1,522 MiB | 1,120 MiB |
| Settled after the last dictation | 867 MiB | 860 MiB |

Idle CPU stayed below 0.1% of one core over the measured interval. Six paired launches with warm system caches took a median of 328 ms before optimization and 253 ms after. Those are fresh processes with cached resources. We did not establish a repeatable cold-boot time.

See [measurement notes](docs/BENCHMARKS.md) for the test setup and caveats.

</details>

<details>
<summary><b>How does this compare with Wispr Flow?</b></summary>

Wispr reports a [latency budget under 700 ms](https://wisprflow.ai/canto-1-results) from the end of speech to visible text, including network, formatting and operating system time. It also reports a 54% reduction in the share of desktop dictations taking longer than one second after introducing Canto 1.

Pigeon’s 127 ms figure measures a shorter path and a specific clip. A speed ratio would be misleading. Wispr’s [Mac requirements](https://docs.wisprflow.ai/articles/1036674442-supported-devices-and-system-requirements) recommend 8 GB of system RAM. We found no matching published process-memory, idle CPU or startup measurements on this hardware.

</details>

## Credits

[Reson8](https://huggingface.co/Reson8) created [Rumble 2 Flash](https://huggingface.co/Reson8/Rumble-2-Flash). Pigeon runs [TypeWhisper’s 8-bit conversion](https://huggingface.co/TypeWhisper/Rumble-2-Flash-8bit) with [MLX](https://github.com/ml-explore/mlx-swift) and [MLX Audio](https://github.com/TypeWhisper/mlx-audio-swift). [Silero VAD](https://github.com/snakers4/silero-vad) detects speech through [FluidInference’s Core ML conversion](https://huggingface.co/FluidInference/silero-vad-coreml).

<p align="center"><a href="LICENSE">Apache 2.0</a>　·　<a href="Sources/ThirdPartyNotices.txt">Third-party notices</a>　·　<a href="https://github.com/yiaany/Pigeon/issues">Report an issue</a></p>
