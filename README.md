<div align="center">
  <br>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/media/wordmark-light.svg">
    <img src="Sources/Assets.xcassets/Wordmark.imageset/Wordmark.svg" width="262" alt="Pigeon">
  </picture>
  <h3>Offline dictation for Mac</h3>
  <p>Hold <kbd>fn</kbd> and speak. Let go and your words land at the cursor.<br>In a message, in your notes, on a train with no signal.</p>
  <br>
  <img src="docs/media/flight.svg" width="880" alt="A pixel pigeon sends a voice wave to a smiling Macintosh.">
  <br><br>
  <a href="https://github.com/yiaany/Pigeon/releases/latest"><b>Download for Mac ↓</b></a>　·　<a href="#get-started">Install</a>　·　<a href="#performance">Speed</a>　·　<a href="#wispr-flow">Pigeon vs. Wispr Flow</a>
  <br><br>
</div>

## Get started

[**Download Pigeon 0.1.0 ↓**](https://github.com/yiaany/Pigeon/releases/download/v0.1.0/Pigeon-0.1.0-arm64.dmg)　·　Apple silicon　·　macOS 15 or later

Open the DMG and drag **Pigeon** into **Applications**. Launch it, choose **Download model** and allow Microphone and Accessibility access. Once the model is on your Mac, you can turn off Wi-Fi.

This build uses an Apple Development signature and has no Apple notarization. If macOS blocks launch, see [Apple’s guide](https://support.apple.com/en-us/102445) or [build from source](CONTRIBUTING.md#build-on-a-mac).

Switched windows too soon? Press <kbd>⌃</kbd> <kbd>⌥</kbd> <kbd>V</kbd> to paste your last dictation again.

<details>
<summary><b>Take a look inside</b></summary>

<p align="center"><img src="docs/media/pigeon.png" width="880" alt="Pigeon showing a bilingual note and recent dictations in five languages."></p>

Search **History** for an old thought or delete a note you no longer need.

</details>

<details>
<summary><b>Go hands-free or change the keys</b></summary>

Tap <kbd>fn</kbd> once to start and again to finish. Press <kbd>Esc</kbd> to cancel. You have six seconds to undo a cancellation.

In **Settings**, click the pencil next to either shortcut. Hold the keys you want together, then release to save. Drag the recording bar to either side of your screen or down to the bottom.

<p align="center"><img src="docs/media/settings.png" width="760" alt="Shortcut, sound and recording bar settings."></p>

</details>

<details>
<summary><b>Teach Pigeon how you write</b></summary>

If “Swift UI” keeps turning up in your notes, add **SwiftUI** to Dictionary and enter “Swift UI” under **Heard as**. In **Style**, choose how Pigeon handles numbers, repeated words and the occasional “um”.

</details>

<details>
<summary><b>What stays on my Mac?</b></summary>

Pigeon processes speech on your Mac and discards the audio. Your transcripts, dictionary and word counts stay in a local database. Delete a single entry or clear History whenever you like.

Pigeon can read up to 240 characters before the cursor for context. It skips recognized secure fields. To insert text, it temporarily uses the clipboard and tries to restore its previous contents. Clipboard managers may keep a copy.

The model downloads from Hugging Face. Pigeon checks GitHub for signed updates about once an hour while running and asks before installing. You can turn off these checks in Settings.

</details>

<h2 align="center" id="performance">How long after you let go?</h2>

<p align="center">About <b>0.15 seconds</b> to save a short dictation in History.<br>We timed 22 synthetic clips, each played five times.</p>

<p align="center">
  <img src="docs/media/benchmarks.svg" width="880" alt="Median time from key release to History was 149 ms. English 127, French 154, Spanish 144, German 146 and Russian 156 ms.">
</p>

<details>
<summary><b>Which words tripped it up?</b></summary>

Pigeon matched **19 of 22 recordings** on every repeat, ignoring case and punctuation. It missed a letter in the Spanish “al lunes”, misheard the French “Peut-on déplacer” and wrote “фичу” for “отчёт” in Russian.

[Read all 22 examples](docs/data/multilingual.csv) · [See the timing and memory tests](docs/BENCHMARKS.md)

</details>

<h2 align="center">Two languages. One take.</h2>

<p align="center">“The train leaves tomorrow morning. <i>Envoie le rapport avant vendredi, s’il te plaît.</i>”</p>

Pigeon follows the switch without a language menu. We paired the same opening line with a French request, then a Spanish one. Both came through word for word on all five plays.

<div align="center">

| Language switch | Recording | Median wait | Matches |
| :--- | ---: | ---: | ---: |
| English → French | 4.44 s | 186 ms | 5/5 |
| English → Spanish | 4.81 s | 187 ms | 5/5 |

</div>

<h2 align="center" id="wispr-flow">Pigeon vs. Wispr Flow</h2>

<p align="center">
  <img src="docs/media/wispr-flow.svg" width="880" alt="On English FLEURS, Pigeon’s model made about 5 word errors per 100 words. Wispr Canto reported 3.6. Lower is better.">
</p>

**Wispr Canto scored better on this English reading test.** Choose Pigeon if you want to dictate offline and keep your voice on your Mac.

<details>
<summary><b>Where do those numbers come from?</b></summary>

We ran Pigeon’s 8-bit model on all 647 recordings in the English FLEURS test set. Wispr published its own English FLEURS score. These were separate tests. The exact clips and scoring rules may differ.

[Our results](docs/BENCHMARKS.md#english-word-errors) · [Wispr’s report](https://wisprflow.ai/canto) · [Published scores](https://benchlm.ai/models/wispr-canto)

</details>

<br>

<p align="center">Pigeon runs <a href="https://huggingface.co/Reson8/Rumble-2-Flash"><b>Rumble 2 Flash</b> by Reson8</a> on your Mac.</p>
<p align="center"><a href="LICENSE">Apache 2.0</a>　·　<a href="CONTRIBUTING.md">Contribute</a>　·　<a href="docs/BENCHMARKS.md#credits">Credits</a>　·　<a href="https://github.com/yiaany/Pigeon/issues">Report an issue</a></p>
