# Danger listener models

These files are the on-device models for the opt-in **danger listener**
(`lib/features/danger_listener/`). They run in a background isolate through
[`sherpa_onnx`](https://pub.dev/packages/sherpa_onnx) 2.0.4 (Apache-2.0,
k2-fsa). No audio leaves the phone, and no audio is written to storage.

The app bundles the models (11.4 MB in total, under the 25 MB budget), so the
feature works offline from the first launch and needs no download. On the
first start of the listener, `DangerModelInstaller` copies the files out of
the APK into app-private storage, because sherpa-onnx loads models from file
paths. It checks each file against the SHA-256 below and refuses a mismatch.
`lib/data/audio/danger_models.dart` repeats the same hashes, and
`test/data/danger_listener_data_test.dart` checks them against these files.

`.gitattributes` marks this folder `-text` so that Git never rewrites line
endings in `tokens.txt` or the CSV, which would break the hashes.

## Keyword spotting: `kws/`

| | |
|---|---|
| Model | `sherpa-onnx-kws-zipformer-gigaspeech-3.3M-2024-01-01` (the `-mobile` build) |
| Architecture | Streaming Zipformer transducer, 3.3M parameters, 16 kHz, 500 BPE (unigram) tokens |
| Training data | GigaSpeech XL, 10,000 h of English. The dataset's own terms were not re-checked. |
| Licence | Apache-2.0. Trained with icefall (Apache-2.0); the model README declares Apache License 2.0. |
| Source | https://github.com/k2-fsa/sherpa-onnx/releases/download/kws-models/sherpa-onnx-kws-zipformer-gigaspeech-3.3M-2024-01-01-mobile.tar.bz2 (archive SHA-256 `2e6ac2577310bfa2f4b6b5fab0478b868c9d0b2cb2c51b3e13b50581b588864d`, matching the release's `checksum.txt`) |
| Docs | https://k2-fsa.github.io/sherpa/onnx/kws/index.html |

| File | Bytes | SHA-256 |
|---|---:|---|
| `encoder-epoch-12-avg-2-chunk-16-left-64.int8.onnx` | 4,000,908 | `7d5a25fbc14b423074fe0c58e1be388ccf3f1a815c649980232a0c47f81875e4` |
| `decoder-epoch-12-avg-2-chunk-16-left-64.onnx` | 1,063,189 | `f61ebd3eed3773a44d088d53dfae92dbb6aec4839f4dcaee2d402414741663a3` |
| `joiner-epoch-12-avg-2-chunk-16-left-64.int8.onnx` | 163,380 | `eae9da0c7e1e6c6a3f4cc42d167899c388f6c6701b94cb96320e4f55df79624c` |
| `tokens.txt` | 5,006 | `fd2ded4050a55d2b1578870ba8697d02371980217806b7558bd0a5cc60f3ba53` |

**Keywords.** The model is open-vocabulary: a keyword is a sequence of its
BPE tokens. The phrase list lives in `lib/data/audio/danger_models.dart`. Its
tokens were produced offline from the model's `bpe.model` by unigram Viterbi
segmentation, which gives the same result as sherpa-onnx `text2token`. That
procedure reproduces every line of the `keywords.txt` sample shipped with the
model. The phrases are:

- English: help me, please help, somebody help, help help, let me go, leave me
  alone, get away, stop it.
- Hindi (romanised): bachao, koi bachao, mujhe chhodo, chhodo mujhe.

Single words such as "help" and "stop" are deliberately left out: they are too
common in ordinary speech and on TV.

**The model is English-only.** The Hindi phrases are spelled with English
sub-word pieces (`▁BA CH A O`). Whether it detects them from real Hindi
speakers is **unverified**. No small, permissively licensed Hindi or Kannada
keyword-spotting model was found.

## Sound tagging: `tagger/`

| | |
|---|---|
| Model | `sherpa-onnx-ced-tiny-audio-tagging-2024-04-19`, int8 (CED-Tiny, 5.5M parameters, AudioSet 527 classes, mAP 48.1 per the authors) |
| Licence | Weights: **Apache-2.0** according to the authors' model card, https://huggingface.co/mispeech/ced-tiny. Note: the CED training code repository (https://github.com/RicherMans/CED) is **GPL-3.0**. Shakti ships only the converted weights, not that code. Flagged for legal review; see `NOTICE`. |
| Paper | Dinkel et al., "CED: Consistent ensemble distillation for audio tagging", arXiv:2308.11957 |
| Source | https://github.com/k2-fsa/sherpa-onnx/releases/download/audio-tagging-models/sherpa-onnx-ced-tiny-audio-tagging-2024-04-19.tar.bz2 (archive SHA-256 `84baf315b57d61aa69480c4fee878dab54cbc7be3e877db334e65d8b087e23c3`, matching the release's `checksum.txt`) |

| File | Bytes | SHA-256 |
|---|---:|---|
| `model.int8.onnx` | 6,133,417 | `73aa22e783115f6a4ae169b36089907e07d0fd44795595eddea9c1bfc74cc945` |
| `class_labels_indices.csv` | 14,675 | `cdd1049833c4b86127c2773ac0d14a2754b6a6d0d1798002ed5c66e699708429` |

**Classes used** (CSV index: AudioSet label):

| Index | AudioSet label |
|---:|---|
| 14 | Screaming |
| 8 | Shout |
| 11 | Yell |
| 22 | Crying, sobbing |
| 443 | Shatter (shown to the user as "Glass breaking") |

Three classes are deliberately excluded because they would cause false alarms:

- 441 "Glass": clinking dishes.
- 13 "Children shouting": playgrounds.
- 427 "Gunshot": firecrackers at festivals.

**Fallback if the CED licence is rejected.** Use
`sherpa-onnx-zipformer-small-audio-tagging-2024-04-15`, which is icefall
Apache-2.0. Its archive is 111 MB and its int8 size has not been measured, so
it would probably need the on-demand download path rather than bundling.

## Caveats

- AudioSet "Screaming" also covers play and excitement. Expect false positives
  from TV, children, cricket crowds and festivals.
  `domain/engines/detection_policy.dart` therefore requires repeated or
  corroborating hits, and every confirmation goes through the cancellable SOS
  countdown.
- Per the research gate in `docs/research/2026-12-shakti-research.md` §5.5,
  measure false alarms per hour on real Indian street, bus and home audio
  before release. The target is at most 1 per 8 h at the default
  sensitivity.
