# Measuring Pigeon on a MacBook Air

[Back to Pigeon](../README.md) · [200 per-dictation observations](data/dictations.csv)

We wanted to know how long a short sentence spends in Pigeon after release, and how much memory repeated dictation leaves behind. These measurements cover the local recognition pipeline in two development builds leading up to 0.1.0.

## Setup

- Apple M5 MacBook Air with 16 GB of unified memory. Both builds used the same Rumble 2 Flash 8-bit weights, Metal, Silero VAD and local SQLite history.
- The optimized build starts loading weights while creating the first window, shortens the silent warmup and uses a soft MLX memory budget of 860 MiB with a 32 MiB reuse cache. The previous cache limit was 96 MiB.
- A separate optimized test process used an offscreen desktop, a disposable database and synthetic mono audio at 48 kHz. It replaced the live microphone with an audio stream, disabled global hooks and sent output to History. It loaded the model once per 100 dictations.
- [Fixtures.zsh](../Tools/Fixtures.zsh) defines the phrases and macOS voices. The short clip is the opening Russian fragment of the mixed sample. Each group of four used short, mixed, short and longer Russian audio, in that order.
- For the first ten short samples, audio arrived in 32 ms blocks at real-time speed. Other clips were queued in blocks with a 120 ms wait before simulated release. The timer stopped when delivery and the history refresh completed. We waited another 100 ms before sampling the settled value for each row.

## Results

| Checkpoint | Baseline | Optimized |
| --- | ---: | ---: |
| Peak process footprint | 1,522 MiB | 1,120 MiB |
| Median during the run | 903 MiB | 910 MiB |
| After dictation 1 | 841 MiB | 818 MiB |
| After dictation 100 | 928 MiB | 920 MiB |
| Idle after an eight-second pause | 867 MiB | 860 MiB |

We sampled macOS process physical footprint using `proc_pid_rusage` at approximately 10 ms intervals for the baseline and 5 ms for the optimized build. The CSV reports each iteration’s highest observed value and the sample nearest the end of its 100 ms pause. Sampling can miss short spikes. The lower peak did not translate to lower median usage during dictation. Footprint remained about 91 MiB above the optimized pre-run idle value after the pause. A longer run would be needed to evaluate retention over a full day.

The README reports medians and nearest-rank 95th percentiles across each clip type. On the ten paced short clips the median went from 137 to 126 ms. All rows reached History. The run did not score transcription accuracy.

## Launch timing

We timed new test processes from launch to model readiness. After one initial launch per build, we alternated the order and recorded six pairs with system caches warm.

| Build | Times in milliseconds | Median |
| --- | --- | ---: |
| Baseline | 332.8, 329.7, 316.5, 321.2, 362.9, 325.3 | 327.5 |
| Optimized | 273.5, 253.4, 252.0, 251.4, 257.1, 252.3 | 252.85 |

Separate first attempts took 6.62 s and 0.62 s respectively. They ran under different cache conditions. Neither is a controlled cold-boot benchmark.

## Comparing other dictation apps

[Wispr’s Canto 1 report](https://wisprflow.ai/canto-1-results) measures through visible text. Our timer ends before external paste. A matched comparison would need identical audio, the same Mac and destination, and a timer covering the final visible character in that destination. No Wispr Flow process ran as part of this test.
