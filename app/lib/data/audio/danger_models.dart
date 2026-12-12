/// Bundled on-device models for the danger listener. Provenance, licences
/// and hashes are documented in `assets/models/README.md` and
/// `assets/models/NOTICE`.
library;

/// One bundled model file.
typedef ModelFile = ({String asset, String name, int bytes, String sha256});

/// Bump when any file below changes so installed copies are replaced.
const dangerModelsVersion = 1;

/// sherpa-onnx-kws-zipformer-gigaspeech-3.3M-2024-01-01 (mobile build).
/// Apache-2.0. Streaming zipformer transducer, 16 kHz, BPE (unigram) tokens.
const kwsEncoder = (
  asset: 'assets/models/kws/encoder-epoch-12-avg-2-chunk-16-left-64.int8.onnx',
  name: 'kws-encoder.int8.onnx',
  bytes: 4000908,
  sha256: '7d5a25fbc14b423074fe0c58e1be388ccf3f1a815c649980232a0c47f81875e4',
);
const kwsDecoder = (
  asset: 'assets/models/kws/decoder-epoch-12-avg-2-chunk-16-left-64.onnx',
  name: 'kws-decoder.onnx',
  bytes: 1063189,
  sha256: 'f61ebd3eed3773a44d088d53dfae92dbb6aec4839f4dcaee2d402414741663a3',
);
const kwsJoiner = (
  asset: 'assets/models/kws/joiner-epoch-12-avg-2-chunk-16-left-64.int8.onnx',
  name: 'kws-joiner.int8.onnx',
  bytes: 163380,
  sha256: 'eae9da0c7e1e6c6a3f4cc42d167899c388f6c6701b94cb96320e4f55df79624c',
);
const kwsTokens = (
  asset: 'assets/models/kws/tokens.txt',
  name: 'kws-tokens.txt',
  bytes: 5006,
  sha256: 'fd2ded4050a55d2b1578870ba8697d02371980217806b7558bd0a5cc60f3ba53',
);

/// sherpa-onnx-ced-tiny-audio-tagging-2024-04-19, int8. CED-Tiny weights by
/// the CED authors (Apache-2.0 per the mispeech/ced-tiny model card).
/// AudioSet, 527 classes, 16 kHz.
const taggerModel = (
  asset: 'assets/models/tagger/model.int8.onnx',
  name: 'ced-tiny.int8.onnx',
  bytes: 6133417,
  sha256: '73aa22e783115f6a4ae169b36089907e07d0fd44795595eddea9c1bfc74cc945',
);
const taggerLabels = (
  asset: 'assets/models/tagger/class_labels_indices.csv',
  name: 'ced-labels.csv',
  bytes: 14675,
  sha256: 'cdd1049833c4b86127c2773ac0d14a2754b6a6d0d1798002ed5c66e699708429',
);

const List<ModelFile> dangerModelFiles = [kwsEncoder, kwsDecoder, kwsJoiner, kwsTokens, taggerModel, taggerLabels];

/// A distress phrase and its model tokens.
///
/// Tokens were produced offline with the model's own `bpe.model` (unigram
/// Viterbi segmentation, the same result as sherpa-onnx `text2token`; it
/// reproduces the sample `keywords.txt` shipped with the model). The model
/// is English-only: Hindi phrases are spelled with English sub-word pieces
/// and their accuracy is unverified on real speakers.
typedef DangerKeyword = ({String label, String tokens, bool hindi});

const List<DangerKeyword> dangerKeywords = [
  (label: 'help me', tokens: '▁HELP ▁ME', hindi: false),
  (label: 'please help', tokens: '▁P LE AS E ▁HELP', hindi: false),
  (label: 'somebody help', tokens: '▁SOME B O D Y ▁HELP', hindi: false),
  (label: 'help help', tokens: '▁HELP ▁HELP', hindi: false),
  (label: 'let me go', tokens: '▁LET ▁ME ▁GO', hindi: false),
  (label: 'leave me alone', tokens: '▁LE A VE ▁ME ▁A L ONE', hindi: false),
  (label: 'get away', tokens: '▁GET ▁AWAY', hindi: false),
  (label: 'stop it', tokens: '▁ST O P ▁IT', hindi: false),
  (label: 'bachao', tokens: '▁BA CH A O', hindi: true),
  (label: 'koi bachao', tokens: '▁K O I ▁BA CH A O', hindi: true),
  (label: 'mujhe chhodo', tokens: '▁MU J HE ▁ CH HO D O', hindi: true),
  (label: 'chhodo mujhe', tokens: '▁ CH HO D O ▁MU J HE', hindi: true),
];

/// Builds a sherpa-onnx keywords file: `tokens @LABEL` per line. Labels use
/// underscores because the format splits on spaces.
String keywordsFileContent([List<DangerKeyword> keywords = dangerKeywords]) =>
    '${keywords.map((k) => '${k.tokens} @${k.label.replaceAll(' ', '_')}').join('\n')}\n';

/// Maps a spotter result (`help_me`) back to the display label (`help me`).
String keywordLabelFromResult(String raw) => raw.trim().replaceAll('_', ' ').toLowerCase();

/// AudioSet classes (CED label index → display label) treated as distress.
/// Deliberately excluded: 441 "Glass" (clinking dishes), 13 "Children
/// shouting" (playgrounds), 427 "Gunshot" (firecrackers at festivals).
const Map<int, String> dangerSoundClasses = {
  14: 'Screaming',
  8: 'Shout',
  11: 'Yell',
  22: 'Crying, sobbing',
  443: 'Glass breaking',
};
