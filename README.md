<div align="center">
  <br>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/media/wordmark-light.svg">
    <img src="Sources/Assets.xcassets/Wordmark.imageset/Wordmark.svg" width="262" alt="Pigeon">
  </picture>
  <h3>Hold a key. Speak. Let go to write.</h3>
  <p>Dictate in multiple languages on your Mac with <a href="https://huggingface.co/Reson8/Rumble-2-Flash">Reson8’s Rumble 2 Flash</a>.<br>Once the model is on your Mac, you can dictate offline.</p>
  <p>
    <img src="docs/media/mac.svg" alt="macOS 15+" height="30">
    <img src="docs/media/chip.svg" alt="Apple silicon" height="30">
    <img src="docs/media/voice.svg" alt="On-device ASR" height="30">
    <a href="LICENSE"><img src="docs/media/license.svg" alt="Apache 2.0 license" height="30"></a>
  </p>
  <p><a href="https://github.com/yiaany/Pigeon/releases"><b>Releases</b></a>　·　<a href="#first-dictation">Get started</a>　·　<a href="#performance">Benchmarks</a>　·　<a href="#wispr-flow">Wispr Flow comparison</a>　·　<a href="CONTRIBUTING.md">Contribute</a></p>
  <br>
  <img src="docs/media/pigeon.png" alt="Pigeon in dark mode with a bilingual note and recent transcripts in five languages" width="940">
</div>

## First dictation

1. [Build Pigeon from source](CONTRIBUTING.md#build-on-a-mac) on an Apple silicon Mac with macOS 15 or later. The first disk image is awaiting notarization.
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

**Switch languages in one recording.** Hold **fn** for both sentences. Pigeon picks up the language change automatically.

> The train leaves tomorrow morning. Envoie le rapport avant vendredi, s’il te plaît.

**Teach Pigeon a name.** If “Swift UI” keeps showing up in your notes, add `SwiftUI` to Dictionary and enter `Swift UI` under **Heard as**.

**Change your mind about a sentence.** In Style, choose whether to keep fillers and repeated words. Turn on digits if you want “three copies” to come out as “3 copies”.

**Move between apps.** Dictate a reply in Mail, then paste it into a note with **⌃⌥V**. The shortcut uses your newest saved transcript even if History is filtered. Deleting that entry makes the previous one the newest.

**Keep the cursor in sight.** Drag the recording bar to the left, right or bottom edge. Pigeon remembers its position. Start and stop sounds are optional.

<details>
<summary><b>What stays on my Mac?</b></summary>

Pigeon processes audio in memory and keeps transcripts, word counts and dictionary entries in a local database. You can delete individual transcripts or clear History. If focus changes before insertion, recover the text from History.

To help with identifiers, Pigeon can read up to 240 characters before the cursor in supported fields. It skips recognized secure fields. Insertion temporarily uses the macOS clipboard and attempts to restore its previous contents. Clipboard managers may retain pasted text.

The initial model download contacts Hugging Face. Automatic checks contact GitHub for a signed update feed about once an hour while Pigeon is running. Turn them off in Settings or use **Check for Updates** from the menu.

</details>

<h2 align="center" id="performance">Five languages, one Mac</h2>

We played 22 synthetic recordings five times each on a **MacBook Air M5 with 16 GB of memory**. Across all 110 runs, Pigeon saved the transcript in a median of **149 ms** after simulated key release. The 95th percentile was **203 ms**. This clock stops before text goes into another app.

<p align="center">
  <img src="docs/media/benchmarks.svg" width="880" alt="Median release to History in milliseconds, by language. English 127, French 154, Spanish 144, German 146, Russian 156.">
</p>

**What happens when the language changes?** We joined two sentences in different voices and played them as one recording. Both combinations matched the reference on every repeat.

| Language switch | Audio | Median | P95 | Matches |
| :--- | ---: | ---: | ---: | ---: |
| English → French | 4.44 s | 186 ms | 332 ms | 5/5 |
| English → Spanish | 4.81 s | 187 ms | 294 ms | 5/5 |

<details>
<summary><b>Where did Pigeon make mistakes?</b></summary>

After ignoring case and punctuation, **19 of 22 distinct clips** matched on every repeat. The same three errors recurred five times each. Spanish lost a letter in “al lunes”, French misheard “Peut-on déplacer” and Russian substituted “фичу” for “отчёт”.

There was one synthetic voice per language. These examples test repeatability on a small set of clean clips. Real speakers, accents and noisy rooms need separate testing.

[See each transcript and reference](docs/data/multilingual.csv) · [Read the method](docs/BENCHMARKS.md)

</details>

<details>
<summary><b>Memory, idle CPU and startup</b></summary>

We measured memory in a separate run of 100 consecutive dictations per build on the same Mac.

| Process footprint | Earlier build | Optimized build |
| :--- | ---: | ---: |
| Before loading the model | 32 MiB | 31 MiB |
| Idle with model loaded | 778 MiB | 769 MiB |
| Median during the run | 903 MiB | 910 MiB |
| Peak during the run | 1,522 MiB | 1,120 MiB |
| Eight seconds after the last dictation | 867 MiB | 860 MiB |

Idle CPU stayed below 0.1% of one core over the measured interval. Six paired launches with warm system caches took a median of 328 ms before optimization and 253 ms after. We did not establish a repeatable cold-boot time.

[Memory and launch measurements](docs/BENCHMARKS.md#memory-and-startup)

</details>

<h2 align="center" id="wispr-flow">How does Pigeon compare with Wispr Flow?</h2>

<p align="center">
  <img src="docs/media/wispr-flow.svg" width="880" alt="Pigeon measured a 149 ms median to History. Wispr Flow targets under 700 ms to visible text and reports 54% fewer desktop dictations taking over a second after Canto 1.">
</p>

Pigeon runs speech recognition locally. Its histogram counts how many recordings finished in each time range. [Wispr’s Canto 1 report](https://wisprflow.ai/canto-1-results) includes network time, formatting and delivery to the screen in its **under-700 ms target**. The bars show the change in slow desktop dictations relative to Wispr’s own baseline.

To compare speed directly, we’d need to play the same recordings through both apps and time the last character appearing in the same editor. [More on the comparison](docs/BENCHMARKS.md#comparing-other-dictation-apps)

## Credits

[Reson8](https://huggingface.co/Reson8) created [Rumble 2 Flash](https://huggingface.co/Reson8/Rumble-2-Flash). Pigeon runs [TypeWhisper’s 8-bit conversion](https://huggingface.co/TypeWhisper/Rumble-2-Flash-8bit) with [MLX](https://github.com/ml-explore/mlx-swift) and [MLX Audio](https://github.com/TypeWhisper/mlx-audio-swift). [Silero VAD](https://github.com/snakers4/silero-vad) detects speech through [FluidInference’s Core ML conversion](https://huggingface.co/FluidInference/silero-vad-coreml).

<p align="center"><a href="LICENSE">Apache 2.0</a>　·　<a href="Sources/ThirdPartyNotices.txt">Third-party notices</a>　·　<a href="https://github.com/yiaany/Pigeon/issues">Report an issue</a></p>
