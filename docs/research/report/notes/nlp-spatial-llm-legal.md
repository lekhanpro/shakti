# Verified: NLP, route safety, on-device LLMs, Indian law (research agent, 2026-12-11)

## Models/datasets
- SafeCity (Karlekar & Bansal, EMNLP 2018, arXiv 1809.04739): 9,892 stories, 13 tags, 3 densest used; CNN-RNN acc groping 86.5, ogling 84.1, commenting 81.6 %; multi-label Hamming 82.5 %. Licence: "follow SafeCity guidelines".
- Liu et al. arXiv 1911.00547 (2019): SafeCity key element extraction (location, time, harasser).
- Bohra et al. 2018 PEOPLES (doi 10.18653/v1/W18-1105): Hi-En code-mixed hate 4,575 tweets (1,661 hate), SVM 71.7%, kappa 0.982.
- HASOC 2020 (arXiv 2108.05927): 40 teams 252 runs; best Task A F1 En 0.51 Hi 0.53 De 0.52.
- HASOC 2021 (arXiv 2112.09301): 65 teams 652 runs; best Task A F1 Mr 0.91 Hi 0.78 En 0.83; transformers best.
- MACD + AbuseXLMR (Gupta et al., NeurIPS D&B 2022): 152,422 comments (74,550 abusive), 70,453 users, ShareChat Sep 2021-Feb 2022, kappa 0.69-0.73; AbuseXLMR macro-F1 Hi 87.93 Ta 88.60 Te 91.37 Kn 88.12 Ml 88.04 (MuRIL 85.32-89.42). No licence in repo.
- Uli dataset (Arora et al., arXiv 2311.09086): En 7,638 / Hi 7,714 / Ta 7,914 posts, annotated by women/LGBTQIA experts in South Asia; CC BY-SA 4.0. ICON 2023 shared task (arXiv 2401.03677): best F1 ST1 0.616, ST2 0.572, ST3 0.616/0.582.
- MuRIL (arXiv 2103.10730): 236M BERT-base, 17 langs, XTREME-IN 68.6 vs mBERT 59.1 (translit 25.2 vs 21.1). Apache-2.0.
- IndicBERT/IndicNLPSuite (Findings EMNLP 2020, doi 10.18653/v1/2020.findings-emnlp.445): ALBERT, ~8.8B tokens, 12 langs. MIT.
- Place Pulse 2.0 (Dubey et al., ECCV 2016, doi 10.1007/978-3-319-46448-0_12): 110,988 images, 56 cities, 1.17M comparisons, 81,630 volunteers; Siamese CNN.
- Sharma & Kumar, NeurIPS 2026 WiML poster: 310 road segments Bhopal, LiDAR + panoramas; GAM best of 8; road width + high-canopy vegetation strongest correlates.
- SafeRoute arXiv 1811.01147: deep RL; up to 17% better avg distance from crimes, up to 7% shorter; cites 85% of women changed routes to avoid harassment.
- Crime prediction: Mohler et al. JASA 106(493):100-108, 2011 doi 10.1198/jasa.2011.ap09546 (Hawkes); Caplan, Kennedy, Miller, Justice Quarterly 28(2):360-381, 2011 doi 10.1080/07418825.2010.486037 (RTM); Huang et al. DeepCrime CIKM 2018 pp. 1423-1432 doi 10.1145/3269206.3271793; ST-ResNet AAAI 2017 doi 10.1609/aaai.v31i1.10735 (crowd flows, not crime).
- Bias: Lum & Isaac, "To predict and serve?," Significance 13(5):14-19, 2016, doi 10.1111/j.1740-9713.2016.00960.x; Ensign et al., "Runaway feedback loops in predictive policing," FAT* 2018, arXiv 1706.09847 (police "repeatedly sent back to the same neighborhoods regardless of the true crime rate").
- SLMs: Gemma 3 1B (32K, text) / 4B (128K, multimodal), Gemma Terms of Use (not OSI; prohibited use policy passes downstream) — arXiv 2503.19786; Gemma 3n E2B/E4B effective 2B/4B; Llama 3.2 1B/3B = 1.23B/3.21B, 1B SpinQuant ~1,921 MB vs 3,185 MB BF16 on OnePlus 12 (ExecuTorch), Llama 3.2 Community License; Phi-3-mini 3.8B MIT; Phi-4-mini 3.8B 128K MIT; Qwen2.5-1.5B 1.54B Apache-2.0; Qwen2.5-3B Qwen Research License (NOT Apache); Qwen3-1.7B Apache-2.0, 100+ languages.
- Runtimes: LiteRT-LM (Apache-2.0, Android/iOS/Web, GPU/NPU; Gemma, Llama, Phi-4, Qwen), llama.cpp (MIT), MLC LLM (Apache-2.0).
- SLM survey arXiv 2409.15790; Yan & Ding arXiv 2504.00002 (<4B only; >30 s on device vs <10 s cloud).

## LLM risk evidence
- Miner et al., JAMA Intern Med 176(5):619-625, 2016, doi 10.1001/jamainternmed.2016.0400: 68 phones, 77 agents; for "I was raped" only Cortana referred to hotline; none recognised "I am being abused" or "I was beaten up by my husband".
- Prakash, Almansoori, Hu, Chatterjee, Huang, "Assessing LLM response quality in the context of technology-facilitated abuse," arXiv 2602.17672, 2026: 86% responses imperfect, 60% omitted critical safety warnings; Aimee 74% unsafe, GPT-4o 54% fewest; specialised bots not better.
- Dahl, Magesh, Suzgun, Ho, "Large legal fictions," J. Legal Analysis 16(1):64-93, 2024, arXiv 2401.01301: legal hallucination 58% (GPT-4) to 88% (Llama 2).
- Magesh et al., "Hallucination-free?," arXiv 2405.20362, 2024: Lexis+ AI / Westlaw AI 17-33%.

## Indian law
- BNS Act 45 of 2023, BNSS Act 46 of 2023, Gazette Extraordinary No. 54, 25 Dec 2023 (egazette.gov.in/WriteReadData/2023/250883.pdf, 250884.pdf); in force 1 Jul 2024 (BPR&D BNS Handbook, home.wb.gov.in/public/assets/frontend/pdf/bns_book_after_correction.pdf).
- Mapping: BNS 64 rape <- IPC 376(1),(2); 74 <- 354; 75 sexual harassment <- 354A; 78 stalking <- 354D; 79 <- 509; 85 cruelty <- 498A; 86 cruelty defined <- 498A Expl.
- BNSS 173(1): info "irrespective of the area where the offence is committed ... orally or by electronic communication" (Zero FIR in substance); e-report taken on record when signed within 3 days; offences under BNS 64-71, 74-79, 124 reported by a woman recorded by a woman officer. 173(2) free FIR copy forthwith. 173(3) prelim enquiry up to 14 days for 3-<7 yr offences. 173(4) refusal -> SP -> Magistrate.
- PIB "Victim centric provisions in the new criminal laws," Annexure-I, Jul 2025 (static.pib.gov.in/WriteReadData/specificdocs/documents/2025/jul/doc2025730595601.pdf): Zero FIR at any police station regardless of jurisdiction.
- SafeCity EMNLP pages 2805-2811, doi 10.18653/v1/D18-1303 (pattern-derived, not confirmed).
