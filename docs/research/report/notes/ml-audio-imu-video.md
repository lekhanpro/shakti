# Verified: ML audio / KWS / SER / IMU / video (research agent, 2026-12-11)

## arXiv ids
- 1910.13801 Banga, Upadhyay, Agarwal, Sharma, Mukherjee, "Indian EmoSpeech Command Dataset: A dataset for emotion based speech recognition in the wild," arXiv 2019. +3.3% avg top-1 over Speech Commands subset for KWS.
- 2608.04176 A. Sharma, S. Ahuja, M. Gautam, S. Kaul, "Smartphone Audio Based Distress Detection," arXiv Aug 2026. "Always Alert": 2-stage on-phone SVM, scream+cry 24/7; false-alarm cost ~ "one Facebook post every 3-4 hours". No detection rate in abstract.
- 1811.01147 Levy, Xiong, Belding, Wang, "SafeRoute: Learning to Navigate Streets Safely in an Urban Environment," arXiv 2018. Deep RL, Boston/NYC/SF; up to 17% better avg distance from crimes, up to 7% shorter paths.
- 2409.15790 Lu et al. (incl. N. D. Lane, M. Xu), "Small Language Models: Survey, Measurements, and Insights," arXiv 2024. 70 SLMs 100M-5B, on-device latency/memory benchmarks.
- 2504.00002 X. Yan, Y. Ding, "Are We There Yet? A Measurement Study of Efficiency for LLM Applications on Mobile Devices," arXiv 2025. Only <4B LLMs run on phones; meaningful output >30 s on device vs <10 s cloud.
- 2506.16066 = D. Kumar, "Cyberbullying Detection in Hinglish Text Using MURIL and Explainable AI," 2025 (NOT violence).

## Table (name | task | size | metric | licence | on-device)
- YAMNet | tagging 521 | ~3.7M weights, 69.2M mult/0.96s | balanced mAP 0.306, d' 2.318 | Apache-2.0 | High. Indices: Screaming 11, Shout 6, Yell 9, Children shouting 10, Crying/sobbing 19, Whimper 21, Glass 435, Shatter 437, Gunshot 421, Explosion 420, Slap 461, Siren 390. Dropped 6 classes on fairness review.
- PANNs CNN14 | 527 | 80.75M params, 42.22 G MACs | mAP 0.431 | MIT | Low. Wavegram-Logmel-CNN mAP 0.439 (prev best 0.392). MobileNetV1/V2 4.80M/4.08M, 3.61/2.81 G, mAP 0.389/0.383 | Med-High
- AST | mAP 0.485; ESC-50 95.6%; SC-V2 98.1% | Low
- EfficientAT mn04/mn10/dymn04 | 0.983M/4.88M/1.97M; 0.11/0.54/0.12 G MACs | mAP 43.2/47.1/45.0; paper 0.483 | MIT | High
- CED Tiny/Mini/Small/Base | 5.5M/10M/22M/86M | AS-2M mAP 48.1/49.0/49.6/50.0 | weights Apache-2.0 per model card (code GPL-3.0) | Tiny/Mini feasible
- BEATs | mAP 50.6 AS-2M; ESC-50 98.1 | Low
- AudioSet | 2,084,320 10-s clips, 5.8k h, 527 classes (632 ontology)
- sherpa-onnx KWS zipformer gigaspeech 3.3M en | ~19 MB dir, encoder 12 MB fp32/4.6 MB int8 | no accuracy published | Apache-2.0 | High. zh-en 3M (2025-12-20): ~38 MB, latency 160/320 ms. No Hindi model.
- Speech Commands v1/v2 | 64,727/105,829 utt; 1,881/2,618 speakers; 35 words | top-1 85.4/88.2 | CC BY 4.0
- Kathbath/IndicSUPERB | 1,684 h, 12 langs, 1,218 contributors, 203 districts, 6 tasks
- IndicWav2Vec | 40 langs pretrain, ASR 9 | MIT
- emotion2vec | 93.79M + 0.20M head | IEMOCAP WA 71.79 UA 72.69; RAVDESS WA 82.43 | MIT | Low. emotion2vec+ base/large ~90M/300M, 9 classes incl fearful
- IEMOCAP ~12 h, 10 actors; RAVDESS 24 actors 7,356 files CC BY-NC-SA 4.0; CREMA-D 7,442 clips 91 actors 6 emotions ODbL
- WEMAC 47 women (UC3M Bindi); DeepBindi acc 74%, F1 80% (snippet), microcontroller
- SisFall 38 subj (23 young,15 elderly), 19 ADL + 15 falls, 4,510 trials, 200 Hz, ~96.1% (inconsistent counts)
- MobiAct 57 subj, 9 ADL + 4 falls, 99.88% IBk 10-fold
- RWF-2000 2,000 clips, 87.25% Flow Gated Network; Hockey 1,000 clips ~90% (snippet); RLVS 2,000 videos 88.2% (snippet)

## Citations
[AS] J. F. Gemmeke et al., "Audio Set: An ontology and human-labeled dataset for audio events," Proc. IEEE ICASSP, 2017, pp. 776-780, doi:10.1109/ICASSP.2017.7952261.
[PANNs] Q. Kong, Y. Cao, T. Iqbal, Y. Wang, W. Wang, M. D. Plumbley, "PANNs: Large-scale pretrained audio neural networks for audio pattern recognition," arXiv:1912.10211, 2019.
[AST] Y. Gong, Y.-A. Chung, J. Glass, "AST: Audio Spectrogram Transformer," Proc. Interspeech, 2021, arXiv:2104.01778.
[EffAT] F. Schmid, K. Koutini, G. Widmer, "Efficient large-scale audio tagging via Transformer-to-CNN knowledge distillation," Proc. IEEE ICASSP, 2023, arXiv:2211.04772.
[CED] H. Dinkel, Y. Wang, Z. Yan, J. Zhang, Y. Wang, "CED: Consistent ensemble distillation for audio tagging," arXiv:2308.11957, 2023.
[BEATs] S. Chen et al., "BEATs: Audio pre-training with acoustic tokenizers," arXiv:2212.09058, 2022.
[YAMNet] TensorFlow Model Garden, "YAMNet," github.com/tensorflow/models/tree/master/research/audioset/yamnet.
[Scream-burn] F. S. Saeed, A. A. Bashit, V. Viswanathan, D. Valles, "An initial machine learning-based victim's scream detection analysis for burning sites," Applied Sciences 11(18):8425, 2021, doi:10.3390/app11188425. RBF-SVM 97% test acc, 98% scream recall, AUC 0.86; LSTM 95%; at -10 dB SNR SVM 91% vs LSTM 66%.
[Scream-constr] B. Gautam, A. Guragain, S. Giri, "Real-time scream detection and position estimation for worker safety in construction sites," arXiv:2411.03016, 2024.
[SC] P. Warden, "Speech Commands: A dataset for limited-vocabulary speech recognition," arXiv:1804.03209, 2018.
[IndicSUPERB] T. Javed et al., "IndicSUPERB: A speech processing universal performance benchmark for Indian languages," arXiv:2208.11761, 2022.
[IndicW2V] T. Javed et al., "Towards building ASR systems for the next billion users," Proc. AAAI, 2022.
[sherpa] k2-fsa, "sherpa-onnx," github.com/k2-fsa/sherpa-onnx (Apache-2.0).
[e2v] Z. Ma et al., "emotion2vec: Self-supervised pre-training for speech emotion representation," arXiv:2312.15185, 2023.
[IEMOCAP] C. Busso et al., Lang. Resour. Eval. 42:335-359, 2008, doi:10.1007/s10579-008-9076-6.
[RAVDESS] S. R. Livingstone, F. A. Russo, PLoS ONE 13(5):e0196391, 2018, doi:10.1371/journal.pone.0196391.
[CREMA-D] H. Cao et al., IEEE Trans. Affective Comput. 5(4):377-390, 2014, doi:10.1109/TAFFC.2014.2336244.
[IITKGP] S. G. Koolagudi, R. Reddy, J. Yadav, K. S. Rao, "IITKGP-SEHSC: Hindi speech corpus for emotion analysis," Proc. ICDeCom, 2011, doi:10.1109/ICDECOM.2011.5738540 (8 emotions incl. fear).
[WEMAC] J. A. Miranda et al., "WEMAC: Women and Emotion Multi-modal Affective Computing dataset," arXiv:2203.00456, 2022.
[DeepBindi] L. Gutierrez-Martin, C. Lopez-Ongil, J. A. Miranda-Calero, "DeepBindi: An end-to-end fear detection system optimized for extreme-edge deployment," IEEE J. Biomed. Health Inform. 30(1):688-699, 2026, doi:10.1109/JBHI.2025.3587961.
[SisFall] A. Sucerquia, J. D. Lopez, J. F. Vargas-Bonilla, Sensors 17(1):198, 2017, doi:10.3390/s17010198.
[MobiAct] G. Vavoulas et al., "The MobiAct dataset: Recognition of activities of daily living using smartphones," Proc. ICT4AWE, 2016, pp. 143-151.
[GuoFall] P. Guo, M. Nakayama, "A feature engineering method for smartphone-based fall detection," Sensors 25(20):6500, 2025, doi:10.3390/s25206500. 99.89% MobiAct KNN; 96.41% cross-dataset; FARSEEING real-world sens 95.35% spec 98.12%.
[Bagala] F. Bagala et al., "Evaluation of accelerometer-based fall detection algorithms on real-world falls," PLoS ONE 7(5):e37062, 2012, doi:10.1371/journal.pone.0037062. 13 algos, 29 real falls; mean sens 57.0±27.3% (max 82.8%), spec 83.0±30.3% (max 98%); 3-85 false alarms/day.
[Theft] "Detecting Phone Theft Using Machine Learning," ACM, doi:10.1145/3209914.3209923 (snippet: all thefts detected, ~1 false alarm/week).
[RWF] M. Cheng, K. Cai, M. Li, "RWF-2000: An open large scale video database for violence detection," Proc. ICPR, 2020, arXiv:1911.05913.
[Hockey] E. Bermejo Nievas et al., "Violence detection in video using computer vision techniques," Proc. CAIP, 2011, pp. 332-339.
[RLVS] M. M. Soliman et al., "Violence recognition from videos using deep learning techniques," Proc. IEEE ICICIS, 2019, pp. 79-84, doi:10.1109/ICICIS46948.2019.9014714.
[DSPEar] P. Georgiev, N. D. Lane, K. K. Rachuri, C. Mascolo, "DSP.Ear: Leveraging co-processor support for continuous audio sensing on smartphones," Proc. ACM SenSys, 2014, arXiv:1409.3206. 3-7x battery vs CPU-only; full day in 80-90% of usage instances (1,320 users).
[Zhidkov] S. Zhidkov et al., "On smartphone power consumption in acoustic environment monitoring applications," Appl. Syst. Innov. 1(1):8, 2018, doi:10.3390/asi1010008. 18 phones, median ~40 h no processing vs ~28 h heaviest; 3/18 <=22 h; radios off.
[SensingKit] K. Katevas, H. Haddadi, L. Tokarchuk, arXiv:1606.05576, 2016.

Unverified: PANNs TASLP details; AST/BEATs params+licence; YAMNet TFLite size/latency; sherpa KWS accuracy; peer-reviewed "bachao" KWS (none — only Down To Earth news on "Rakshak" student app).
