# Measuring Pigeon on a MacBook Air

[Back to Pigeon](../README.md) · [110 language runs](data/multilingual.csv) · [200 memory observations](data/dictations.csv)

The timing and memory studies used an Apple M5 MacBook Air with 16 GB of unified memory and the same Rumble 2 Flash 8-bit model. The language study measured time to a saved transcript. The memory study compared two builds under repeated use.

## Five languages and two switches

![Median, 95th percentile and normalized matches by language](media/benchmarks.svg)

| Voice or pair | Clips × plays | Mean audio | Median | P95 | Longest wait | Matches |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| English · Samantha | 4 × 5 | 1.80 s | 127 ms | 172 ms | 313 ms | 20/20 |
| French · Thomas | 4 × 5 | 2.05 s | 154 ms | 161 ms | 357 ms | 15/20 |
| Spanish · Paulina | 4 × 5 | 2.36 s | 144 ms | 195 ms | 603 ms | 15/20 |
| German · Anna | 4 × 5 | 2.21 s | 146 ms | 181 ms | 186 ms | 20/20 |
| Russian · Milena | 4 × 5 | 2.13 s | 156 ms | 181 ms | 203 ms | 15/20 |
| English → French | 1 × 5 | 4.44 s | 186 ms | 332 ms | 332 ms | 5/5 |
| English → Spanish | 1 × 5 | 4.81 s | 187 ms | 294 ms | 294 ms | 5/5 |
| **All** | **22 × 5** | **2.34 s** | **149 ms** | **203 ms** | **603 ms** | **95/110** |

### How we timed it

1. [Generate the audio](../Tools/Languages.zsh) with macOS voices and FFmpeg. The [four prompts](../Tools/Multilingual.tsv) cover a report, a train, a meeting and a window. For the mixed clips, join the English train sentence to the French or Spanish report request. This tests a switch at a sentence boundary with a change of speaker.
2. Load the model once in an optimized test process with an offscreen window and temporary History. Disable global shortcuts and external insertion. Play 48 kHz mono samples at real-time speed in blocks of up to 1,536 frames (32 ms). Advance seven positions through the 22 clips each time, wrapping around at the end. Repeat the cycle five times.
3. Start the timer at simulated key release, wait for delivery and the History refresh, then stop. Check that the saved count advanced and wait 100 ms before the next trial. Physical keyboard events, microphone capture and external paste fall outside the timer.
4. Pool the individual observations for each row. P95 is the nearest-rank 95th percentile, which is the slowest run in a group of five. The overall median uses all 110 observations. See the [individual runs](data/multilingual.csv).

### What the model heard

Lowercase both strings and compare their Unicode word tokens in order (Python `re.findall(r"\w+", text.lower())`). Accents matter. Case, punctuation and whitespace do not. Three clips differed on every repeat.

| Clip | Reference excerpt | Transcript excerpt |
| :--- | :--- | :--- |
| French 3 | Peut-on déplacer | Peu ont déplacé |
| Spanish 3 | al lunes | a lunes |
| Russian 1 | отправь отчёт | отправь фичу |

The voices, lengths and sentence structures vary across languages. Each clip repeats the same audio, so this small check cannot establish accuracy across speakers or rank languages by speed. The [upstream model card](https://huggingface.co/Reson8/Rumble-2-Flash) and the [configuration of the weights Pigeon downloads](https://huggingface.co/TypeWhisper/Rumble-2-Flash-8bit/blob/feb7feb016e58ec3f39f961dfb78e4837325a0d1/config.json) list different language counts. The table covers the five we tested.

## Memory and startup

### Setup

- Apple M5 MacBook Air with 16 GB of unified memory. Both builds used the same Rumble 2 Flash 8-bit weights, Metal, Silero VAD and local SQLite history.
- The optimized build starts loading weights while creating the first window, shortens the silent warmup and uses a soft MLX memory budget of 860 MiB with a 32 MiB reuse cache. The previous cache limit was 96 MiB.
- A separate optimized test process used an offscreen desktop, a disposable database and synthetic mono audio at 48 kHz. It replaced the live microphone with an audio stream, disabled global hooks and sent output to History. It loaded the model once per 100 dictations.
- [Fixtures.zsh](../Tools/Fixtures.zsh) defines the phrases and macOS voices. The short clip is the opening Russian fragment of the mixed sample. Each group of four used short, mixed, short and longer Russian audio, in that order.
- For the first ten short samples, audio arrived in 32 ms blocks at real-time speed. Other clips were queued in blocks with a 120 ms wait before simulated release. The timer stopped when delivery and the history refresh completed. We waited another 100 ms before sampling the settled value for each row.

### Results

| Checkpoint | Baseline | Optimized |
| --- | ---: | ---: |
| Peak process footprint | 1,522 MiB | 1,120 MiB |
| Median during the run | 903 MiB | 910 MiB |
| After dictation 1 | 841 MiB | 818 MiB |
| After dictation 100 | 928 MiB | 920 MiB |
| Idle after an eight-second pause | 867 MiB | 860 MiB |

We sampled macOS process physical footprint using `proc_pid_rusage` at approximately 10 ms intervals for the baseline and 5 ms for the optimized build. The CSV reports each iteration’s highest observed value and the sample nearest the end of its 100 ms pause. Sampling can miss short spikes. The lower peak did not translate to lower median usage during dictation. Footprint remained about 91 MiB above the optimized pre-run idle value after the pause. A longer run would be needed to evaluate retention over a full day.

On the ten paced short clips the median went from 137 to 126 ms. All rows reached History. This earlier run did not score transcription accuracy.

### Launch timing

We timed new test processes from launch to model readiness. After one initial launch per build, we alternated the order and recorded six pairs with system caches warm.

| Build | Times in milliseconds | Median |
| --- | --- | ---: |
| Baseline | 332.8, 329.7, 316.5, 321.2, 362.9, 325.3 | 327.5 |
| Optimized | 273.5, 253.4, 252.0, 251.4, 257.1, 252.3 | 252.85 |

Separate first attempts took 6.62 s and 0.62 s respectively. They ran under different cache conditions. Neither is a controlled cold-boot benchmark.

## English word errors

![English word errors per hundred words for Pigeon and Wispr Flow](media/wispr-flow.svg)

| Model | English FLEURS word error rate | Source |
| --- | ---: | --- |
| Rumble 2 Flash, Pigeon’s 8-bit version | 5.05% | [Counts for 647 recordings](data/fleurs-en.csv) |
| Canto, Wispr Flow | 3.6% | [Wispr launch evaluation](https://wisprflow.ai/canto) · [Results transcribed by BenchLM](https://benchlm.ai/models/wispr-canto) |

We used all 647 recordings in the [Google FLEURS US English test split](https://huggingface.co/datasets/google/fleurs/tree/main/data/en_us). Each recording contains somebody reading prepared text. We decoded each file once with [Pigeon’s speech engine](../Sources/SpeechEngine.swift), the [pinned 8-bit weights](https://huggingface.co/TypeWhisper/Rumble-2-Flash-8bit/tree/feb7feb016e58ec3f39f961dfb78e4837325a0d1), automatic language detection and an empty context prompt. The model received 16 kHz mono samples directly, without a microphone, speech gate, dictionary or text insertion.

We counted 429 substitutions, 104 missing words and 202 extra words. Dividing those 735 edits by 14,557 reference words gives 5.0491%. The README rounds the original rate to one decimal place.

Wispr reports an English FLEURS subset without contextual prompting. We could verify neither the exact recording list nor its normalization rules. These are separate evaluations on a shared public dataset. They tell us about English read speech. They cannot establish which app handles conversation, mixed languages or background noise better.

### Check the score

- Place the [test metadata](https://huggingface.co/datasets/google/fleurs/resolve/main/data/en_us/test.tsv) in `.build/fleurs/test.tsv`. Decode the corresponding [audio](https://huggingface.co/datasets/google/fleurs/resolve/main/data/en_us/audio/test.tar.gz) with `SpeechEngine.decode(audio, prompt: "")`. Save one filename, a tab and its transcript per line in `.build/fleurs/pred.tsv`.
- With `whisper-normalizer==0.1.12` and `jiwer==3.1.0`, run `python3 Tools/ScoreFleurs.py`. The [scorer](../Tools/ScoreFleurs.py) uses the dataset’s normalized reference column, then applies the same English text normalizer to both sides. Parentheses are stripped while retaining the words inside because speakers read them aloud. Passing the raw punctuated references through the normalizer instead dropped those words and inflated the result to 6.91%.
- Run `python3 Tools/BenchmarkCharts.py` to draw both charts from the checked-in counts. The per-clip file contains only identifiers and edit counts.

### Why there’s no speed ranking

[Wispr’s latency target](https://wisprflow.ai/canto-1-results) covers the time from the end of speech until words appear on screen. Our timing ends at History, before insertion into another app. A target and an observed median answer different questions.

## Credits

[Reson8](https://huggingface.co/Reson8) created [Rumble 2 Flash](https://huggingface.co/Reson8/Rumble-2-Flash). Pigeon uses [TypeWhisper’s 8-bit conversion](https://huggingface.co/TypeWhisper/Rumble-2-Flash-8bit) with [MLX](https://github.com/ml-explore/mlx-swift) and [MLX Audio](https://github.com/TypeWhisper/mlx-audio-swift). [Silero VAD](https://github.com/snakers4/silero-vad) detects speech through [FluidInference’s Core ML conversion](https://huggingface.co/FluidInference/silero-vad-coreml). See the [third-party notices](../Sources/ThirdPartyNotices.txt).
