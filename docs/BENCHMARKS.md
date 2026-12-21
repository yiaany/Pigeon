# Measuring Pigeon on a MacBook Air

[Back to Pigeon](../README.md) · [110 language runs](data/multilingual.csv) · [200 memory observations](data/dictations.csv)

Both studies used an Apple M5 MacBook Air with 16 GB of unified memory and the same Rumble 2 Flash 8-bit model. The language study measured time to a saved transcript. The memory study compared two builds under repeated use.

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
4. Pool the individual observations for each row. P95 is the nearest-rank 95th percentile, which is the slowest run in a group of five. The overall median uses all 110 observations. Run `python3 Tools/BenchmarkCharts.py` to redraw both charts from the [recorded results](data/multilingual.csv).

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

## Comparing other dictation apps

![Pigeon latency histogram and Wispr Flow desktop changes](media/wispr-flow.svg)

[Wispr’s Canto 1 report](https://wisprflow.ai/canto-1-results) measures through visible text. Our timer ends before external paste. A matched comparison would need identical audio, the same Mac and destination, and a timer covering the final visible character in that destination. No Wispr Flow process ran as part of this test.

The report gives a latency budget of under 700 ms and a 54% reduction in desktop dictations taking longer than one second. The chart indexes the earlier level to 100, so the new level is 46. Those values express a relative change. Wispr’s [Mac requirements](https://docs.wisprflow.ai/articles/1036674442-supported-devices-and-system-requirements) describe whole-system memory. We found no comparable published process footprint, idle CPU or startup measurement on this Mac.
