# Shakti research brief: evidence, gaps, next feature, on-device AI, maps and glass

*Prepared 2026-12-10 against `main` at `520dbc2` (Shakti 2.0.0). Scope: the Android app in `app/` and the guardian site in `web/`.*

## How to read this document

- Every factual claim has a link. Each source has an **evidence tier**:
  - **[F]** I read the full text, or the full official page.
  - **[A]** I read only the abstract, a catalogue record or the official landing page.
  - **[S]** Secondary: the figure comes from a news report or a search-engine summary of the source, because I could not open the original. Some fetches returned 403 errors or the host could not be resolved.
- **UNVERIFIED** marks anything I could not confirm. This includes product status, licences I did not re-check, and numbers that appear only in secondary reports. Confirm these before quoting them publicly.
- Numbers that change often, such as package versions, likes and model sizes, are correct as of December 2026.

---

## Executive summary

1. **Apps are not shown to cut violence.** Safety apps make users feel safer. No study I found shows that they reduce victimisation. Most apps offer the same emergency-and-tracking features, and only **15% work offline** ([Rahman et al. 2025](https://formative.jmir.org/2025/1/e66247)). Shakti's offline-first SMS path is a real point of difference.
2. **Shakti is aimed at strangers, but most recorded harm is at home.** India's largest recorded category of crime against women is **cruelty by a husband or relatives (31.4% in 2022)**. NFHS-5 puts spousal violence at **29.3%**, and only **~13.5%** of affected women seek help. Shakti's features, like most safety apps, focus on stranger danger. Bivens & Hasinoff (2018) criticise exactly this bias.
3. **Recommended next main feature: "Safe Home".** It is a covert, encrypted, offline record of domestic abuse, with a safety plan and an export for Protection Officers. It reuses the duress PIN, the decoy screen, AES-GCM and PDF export, and it needs no new network dependency.
   - **Alternate 1:** an offline city safety pack (vector map, havens and lit-street data).
   - **Alternate 2:** an opt-in on-device distress-sound trigger that feeds the existing countdown.
4. **On-device AI stack:**
   - Use `sherpa_onnx` (Apache-2.0) as the single audio runtime, for VAD, offline keyword spotting and audio tagging (its tagging model's training data is UNVERIFIED).
   - Use YAMNet (521 AudioSet classes, about 3.7M parameters) through `tflite_flutter` as the reference scream and shout classifier.
   - Use a rule-based detector for falls and struggles. All recommended plugins declare minSdk 24 or lower.
   - **Do not ship an on-device LLM yet.** Gemma 4 E2B is Apache-2.0 but 2.58 GB. The current Flutter wrapper for it needs API 30 and arm64, while Shakti supports API 24 and up.
5. **Map stack: move to MapLibre (`maplibre_gl`) with OpenFreeMap vector tiles.**
   - **Do this soon.** The current tile source, `tile.openstreetmap.org`, forbids offline use and may block apps without notice.
   - OpenFreeMap tiles stop at zoom 14, and one city is about 450 tiles, within its 3,000-tile offline cap (the 50 MB cap is unchecked). Self-hosted Protomaps extracts cover larger areas.
   - Geocoding: Photon for search and Nominatim (cached) for reverse lookups.
   - Routing: keep FOSSGIS OSRM for alpha. Plan to self-host Valhalla or OSRM.
   - Indian boundary depiction is a legal risk for any OSM-derived basemap.
6. **Glass: keep the in-house shader.** The best-known package, `liquid_glass_renderer`, describes itself as experimental. It needs Flutter GPU, which is still in preview, and it allows only 16 shapes per layer. Profile our 25-sample shader on a low-end Android phone.

---

## 1. Literature survey

### 1.1 Evaluations of safety apps

| # | Source (year) | Tier | Method | Key finding | Implication for Shakti |
|---|---|---|---|---|---|
| L1 | Eisenhut, Sauerborn, García-Moreno, Wild, *Mobile applications addressing violence against women: a systematic review*, BMJ Global Health 5:e001954 (2020). [PMC](https://pmc.ncbi.nlm.nih.gov/articles/PMC7204921/) | S | PRISMA-guided search of app stores and Google, August 2018. 327 apps screened, 171 included. | **46.8%** of apps mainly offer short-term emergency functions. Most rely on "one-time emergency or avoidance solutions" rather than prevention. The authors call for research on data security, personal safety and efficacy. | An SOS button alone is a commodity. Shakti's value has to come from reliability (offline SMS) and from features beyond the moment of crisis. |
| L2 | Rahman et al. (icddr,b), *Mobile Apps to Prevent VAWG: Systematic App Research and Content Analysis*, JMIR Formative Research (2025), doi:10.2196/66247. [Journal](https://formative.jmir.org/2025/1/e66247) | F | PRISMA, PROSPERO CRD42024500431. Store search April–May 2024 in 15 languages, including Hindi and Urdu. 432 apps found, 178 included. | **80%** have GPS, but **only 15% (27/178) work offline**. 74% come from the private sector. South Asia hosts 17% of apps. New releases have fallen since 2020. The authors recommend offline functionality, public-sector collaboration and AI threat detection. | This is the strongest independent support for Shakti's offline-first design. Treat "works without data" as a headline claim, then test it on real devices. |
| L3 | Doria et al., *Women's experiences of safety apps for sexualized violence: a narrative scoping review*, BMC Public Health 21:2330 (2021). [PMC](https://pmc.ncbi.nlm.nih.gov/articles/PMC8719390/) | F | Scoping review of MEDLINE, Embase, PsycINFO and Scopus, January 2020. 7 studies, mostly from the US. | Privacy was the most prominent theme. The main barrier was **a partner who monitors the phone**. Apps were seen as easy to use. Some women felt an app added nothing a phone could not already do. | Stealth, the decoy screen and the duress PIN address the main barrier women report. Any new feature has to survive a partner inspecting the phone. |
| L4 | Maxwell, Sanders, Skues & Wise, *A Content Analysis of Personal Safety Apps: Are They Keeping Us Safe or Making Us More Vulnerable?*, Violence Against Women 26(2) (2020). [BL record](https://eld.bl.uk/catalog/100095855286_0x000001) | S | Content analysis of iTunes and Google Play apps (Australia). | The most common features are location services, personal alarms, crowd-sourced hot spots and geofencing. Few studies test whether apps reduce stranger violence. A secondary summary says the apps **reduce fear more than victimisation**. A Scottish government review cites this paper for the **false sense of security** risk ([Transport Scotland](https://transport.gov.scot/publication/there-s-an-app-for-that-women-s-safety-on-public-transport-in-scotland/ethical-issues)). | Our copy must not promise safety. The README already says route scores are "not a guarantee". Keep that discipline everywhere. |
| L5 | Bivens & Hasinoff, *Rape: is there an app for that? An empirical analysis of the features of anti-rape apps*, Information, Communication & Society 21(8):1050–67 (2018; online 2017). [T&F figshare](https://tandf.figshare.com/articles/Rape_is_there_an_app_for_that_An_empirical_analysis_of_the_features_of_anti-rape_apps/4856081) | S | "Feature analysis" of 215 apps and 807 features. | Apps reproduce rape myths, especially **stranger danger**. Features mostly alert others during an incident. The authors argue the limits are cultural, not technical. | Shakti's 2.0 features (Ride Safe, Walk With Me, the map) are aimed at strangers. This study and the NCRB and NFHS data in §1.2 support adding a feature for harm by known people. |
| L6 | *Enlisting friends to reduce sexual victimization risk: There's an app…* (rest of title **UNVERIFIED**; only a truncated slug was seen), Journal of American College Health (2018), doi:10.1080/07448481.2018.1446439. [Record](https://informahealthcare.com/doi/abs/10.1080/07448481.2018.1446439) | S | Mixed-methods feasibility study of **Circle of 6**: 44 college women over two months. **Authors UNVERIFIED** (the abstract page returned 403). | Uptake was low. Some women saw the app only as an emergency tool, and it did not fit their real-world needs. A 2020 dissertation found no difference between Circle of 6 or Hollaback! and a control ([UConn](https://digitalcommons.lib.uconn.edu/dissertations/2612)). | Women who install an app may never use it. Features that are useful every day, such as check-ins, rides and journaling, keep people engaged until an emergency. |
| L7 | Amnesty International, *More than an app: the Panic Button, one year on* (2015). [Amnesty](https://www.amnesty.org/en/latest/campaigns/2015/07/panic-button-one-year-on/) | F | Field deployment with more than 120 activists in 17 countries. | Testers reported "technical problems, weak network coverage in remote areas and patchy GPS signal". The app was most useful alongside a plan agreed with contacts: "Security is community." | Shakti should send last-known location with an accuracy and age stamp, as it already does, and offer a guardian safety plan, not only an SOS button. |
| L8 | *Freedom from Feardom: harnessing women empowerment through personal safety mobile applications*, Journal of Information & Knowledge Management (2024). [EBSCO](https://www.ebsco.com/articles/business-and-management/ca094bf0-875d-5378-bdd2-b2b187dc95bf/freedom-from-feardom-harnessing-women-empowerment-through-personal-safety-mobile-applications) | S | Survey of 210 Indian women using the Fogg model and TAM. **Authors UNVERIFIED.** | Social norms, facilitating conditions and **trust** drive perceived usefulness. Technology stress and self-efficacy drive ease of use. | Trust is earned through open source, no account, and truthful channel status. Shakti already does all three, so make them visible during onboarding. |
| L9 | Centre for Internet & Society, *Evaluating Safety Buttons on Mobile Devices* (preview, 2016). [CIS](https://cis-india.org/raw/evaluating-safety-buttons-on-mobile-devices-preview) | S | Planned review of 26 Indian safety apps: permissions, privacy policies and user testing. | Preliminary testing found many apps "lack technical quality and are prone to failure". It also raised literacy and accessibility concerns. The final report is **UNVERIFIED**; I did not find it. | Reliability is the product. Continue the physical-device certification listed as outstanding in `PRODUCT.md`. |
| L10 | Delhi Police **Himmat** app, Lok Sabha answer (2015). [eparlib](https://eparlib.nic.in/bitstream/123456789/658440/1/13138.pdf) | S | Parliamentary answer. | By 25 February 2015: 30,867 downloads and 5,356 registrations. Of **1,510 SOS calls, all but 2 were tests**. **UNVERIFIED at source**: the host could not be resolved, so the figures come from a search summary. A 2017 report says the app "failed" ([SheThePeople](https://www.shethepeople.tv/news/a-year-on-sos-app-fails-safety-test/)). | Test and false SOS traffic can swamp real alerts. Shakti's countdown, swipe-to-cancel and PIN-gated resolution are the right defences. Add a "test mode" that never contacts anyone. |

### 1.2 India: scale and setting

| # | Source (year) | Tier | Method | Key finding | Implication |
|---|---|---|---|---|---|
| L11 | NCRB, *Crime in India 2022*, reported by [Business Standard](https://business-standard.com/india-news/crime-against-women-up-4-in-2022-delhi-most-unsafe-metro-city-ncrb-123120400389_1.html) and [Tribune](https://www.tribuneindia.com/news/india/every-hour-52-crimes-against-women-cases-registered-in-india-in-2022-569041). *Crime in India 2023* reported by [Deccan Herald](https://www.deccanherald.com/india/india-records-close-45-lakh-crimes-against-women-in-2023-ncrb-report-3748058). | S | Police-recorded crime. | **2022: 445,256** cases, or 66.4 per lakh women. Breakdown: cruelty by husband or relatives **31.4%**, kidnapping and abduction 19.2%, assault on modesty 18.7%, rape 7.1%. **2023: 448,211** cases, or 66.2 per lakh. Recorded crime understates real prevalence. | The largest recorded category happens at home. See §2 and the main feature in §4. |
| L12 | NFHS-5 (2019–21). Spousal violence **29.3%** ([analysis, PMC9764516](https://pmc.ncbi.nlm.nih.gov/articles/PMC9764516)). Help-seeking **13.5%** (95% CI 12.8–14.2) ([BMC Public Health 2022, s12889-022-14650-3](https://link.springer.com/10.1186/s12889-022-14650-3)). Women who own a phone they use themselves: about **54%**, 69.4% urban and 46.6% rural ([Down To Earth](https://www.downtoearth.org.in/economy/what-does-nfhs-5-data-tell-us-about-state-of-women-empowerment-in-india-80920)). | S | National household survey. | Most survivors of spousal violence do not seek formal help. Nearly half of women do not own a phone they use themselves. | (a) Help has to be private and low-friction. (b) Shared or watched phones are normal, so stealth matters. (c) The guardian path must work on any phone (SMS and a browser link), which Shakti already supports. |
| L13 | GSMA, *Mobile Gender Gap Report 2024*. [GSMA](https://www.gsma.com/r/gender-gap-2024/), India figure via [tele.net](https://tele.net.in/womens-internet-adoption-on-mobile-phones-reaches-37-per-cent-in-india-says-gsma-report/) | S | Survey across low- and middle-income countries. | Women's mobile internet adoption in India is **37%**. The gender gap fell from 40% to 30%. | Most Indian women are offline or only intermittently online. Offline SMS and offline content are central to the product, not edge cases. |
| L14 | Jagori & UN Women, *Safe Cities* Delhi baseline (2010 data, 2011 report), as cited in a [KTH/Routledge chapter](https://www.sakraplatser.abe.kth.se/wp-content/uploads/sites/60/2020/07/10.4324_9780429352775-16.pdf) | S | Survey of 5,000 people in Delhi. | About **66%** of women and girls had been sexually harassed in public spaces. **51.4%** named public buses as the most common place. | This supports Ride Safe and the transport guides. The data are old, so do not present them as current. |
| L15 | Borker, *Safety First: Perceived Risk of Street Harassment and Educational Choices of Women*, World Bank Policy Research Working Paper 9731 (2021). [PDF](https://documents1.worldbank.org/curated/en/723631626710146405/pdf/Safety-First-Perceived-Risk-of-Street-Harassment-and-Educational-Choices-of-Women.pdf) | S | University of Delhi students' choice sets, mapped routes, and SafetiPin and Safecity crowd data. | Women choose lower-ranked colleges than men in order to get safer commutes. They would pay about **₹18,800 a year** more for a route one standard deviation safer. A critic notes this is mostly correlation ([WEF](https://www.weforum.org/stories/2017/12/indias-women-are-choosing-to-go-to-worse-colleges-than-men/)). | How safe a route feels shapes life choices. This supports investing in route and haven information that works offline (Alternate 1). |
| L16 | Safetipin, *Comparative Analysis of Safety Audits in Delhi, Bogotá, Nairobi* (2016). [PDF](https://safetipin.com/wp-content/uploads/2020/01/Comparative-Analysis-Report-on-Safety-Audits-in-Delhi-Bogota-Nairobi_Safetipin_2016.pdf) | S | Audit on 9 parameters: lighting, openness, visibility, people, security, walkpath, public transport, gender usage and feeling. | "**Lighting has the maximum impact** on the perception of safety", followed by gender usage and visibility. These are organisational reports, not peer-reviewed. | Route scoring should weight lighting (OSM `lit=*`, streetlamps) and busy places (open shops, 24/7 pharmacies). Shakti's map already has a 24/7 filter. |
| L17 | CEQUIN, Delhi last-mile study (November 2026), reported by [YourStory](https://yourstory.com/herstory/2026/11/nearly-9-in-10-women-girls-feel-unsafe-walking-metro-bus-stops-delhi-study) and [Siasat](https://www.siasat.com/nearly-9-in-10-women-feel-unsafe-walking-to-metro-bus-stops-study-3586252/amp/) | S | 1,588 women, girls and LGBTQ+ respondents. Original report not opened (403). | **Nearly 9 in 10** feel unsafe walking to the nearest metro or bus stop. | The risky part of a trip is the walk to and from the stop. Walk With Me plus haven guidance targets this. |
| L18 | Ola Mobility Institute survey, reported by [Business Standard](https://www.business-standard.com/article/news-ians/only-9-women-feel-indian-public-transport-is-very-safe-119030700759_1.html) (2019, from the URL date; **UNVERIFIED**) | S | 9,935 women in 11 cities. | Only **9%** feel Indian public transport is "very safe". | Context for Ride Safe. The source is an industry body, so check the original before reusing it. |
| L19 | Department of Telecommunications panic-button rule (April 2016; phones sold from 1 January 2017). [TechCrunch](https://techcrunch.com/2016/04/27/india-panic-button/), [AOSP Emergency Affordance](https://source.android.com/docs/core/connect/emergency-affordance) | S | Regulation and Android platform documentation. | Phones must have a panic trigger: key 5 or 9 on feature phones, or three presses of the power button on smartphones. AOSP notes that three power presses are **not supported in the reference implementation** because they conflict with camera gestures, so support varies by manufacturer. | This matches the README's warning that the power trigger "behaves differently across devices". Keep two independent triggers and say plainly which one works on each device. |
| L20 | Emergency Response Support System (ERSS-112), [Rajya Sabha answer, Dec 2023](https://rsdebate.nic.in/bitstream/123456789/745509/1/PQ_262_20122023_S192_p96_p97.pdf). Further figures via search summaries. | S | Parliamentary answers. | 10.89 crore calls in FY2022-23. **36.29 crore calls** by 30 April 2024, and **14.36 lakh** downloads of the 112 India app. Bengaluru's Namma 112 handled about 5.2 lakh calls in 2025 ([Deccan Herald](https://www.deccanherald.com/amp/story/india%2Fkarnataka%2Fbengaluru%2Fbengalurus-namma-112-handles-52-lakh-calls-in-2025-tech-upgrades-cut-hurt-cases-by-9-3879463)). | People call 112 by number and rarely install the app. Shakti should keep one-tap 112, 181 and 1091 dialling, and should not try to replace 112. |

### 1.3 Evidence on false alarms and privacy

| # | Source (year) | Tier | Finding | Implication |
|---|---|---|---|---|
| L21 | Apple Crash Detection ski-season false calls (2022–23): [Colorado Sun](https://coloradosun.com/?p=310789), [MacRumors](https://www.macrumors.com/2023/01/14/apple-feedback-on-false-911-calls/), [Hackaday](https://hackaday.com/2023/02/09/ski-season-sees-apples-crash-detection-system-fire-deluge-of-false-positives) | S | Summit County, Colorado logged 71 automated notifications in one weekend, and none were emergencies. A Japanese resort area logged 134 false calls in about five weeks. Apple later tuned the model and added a "was this a false alarm?" prompt. | Automatic triggers create false alarms at scale. Any AI trigger must go through Shakti's countdown and cancel window and must alert **trusted contacts, never 112 automatically**. |
| L22 | Sucerquia, López & Vargas-Bonilla, *Real-Life/Real-Time Elderly Fall Detection with a Triaxial Accelerometer*, Sensors 18(4):1101 (2018). [PMC5948550](https://pmc.ncbi.nlm.nih.gov/articles/PMC5948550/) | F | Waist-belt accelerometer. **99.28% sensitivity** in cross-validation on SisFall (lab data). In about **170 hours of real full-day wear there were 16 false positives**, roughly one every 10 hours. One participant needed the device moved after bumping furniture. No real falls happened, so real-world sensitivity is unknown. A separate figure I saw only in a search summary (0.56 false alarms per hour in another real-world study) is **UNVERIFIED** and not used here. | Even a good detector, worn in a fixed place, raises a false alarm about every 10 hours. A phone in a bag or pocket is likely worse (UNVERIFIED). IMU "struggle detection" cannot be an automatic trigger without a confirmation step. |
| L23 | The Markup, *Life360 is selling precise location data…* (December 2021). [The Markup](https://themarkup.org/privacy/2021/12/06/the-popular-family-safety-app-life360-is-selling-precise-location-data-on-its-tens-of-millions-of-user) | S | Life360 earned $16M in 2020 from selling location data to about a dozen brokers. It then said it would stop selling precise data. | Shakti's model (local-first, no ad SDKs, open source) is a real trust advantage. Say so in the store listing. |

**Gaps I could not fill with solid evidence (do not cite these):**

- Harassment rates for **ride-hailing and auto-rickshaws** specifically in Indian cities. The only figure I found comes from an Uber-funded Oxford Economics report: 75% of women commuters cite safety as their reason for using ride-hailing ([Uber newsroom](https://www.uber.com/en-IN/newsroom/empowering-women-transforming-economies-the-impact-of-ride-hailing-in-india)). It has a conflict of interest.
- Peer-reviewed studies of **using a panic app under acute stress**. The closest is the RESCUER work on one-click and guided interaction under induced cognitive load ([JMIR Formative 2022](https://formative.jmir.org/2022/2/e32982/PDF), relevance UNVERIFIED).
- No **RCT** of any safety app's effect on victimisation exists in what I searched.

---

## 2. Problem statement and use cases

**Problem.** Indian women face violence in two very different settings. One is public space and transport, where harassment is near-universal and perceived risk changes education and work choices (L14, L15, L17). The other is the home, which is the largest recorded category (L11). Survivors there rarely seek help (L12), and the main barrier to using an app is a partner checking the phone (L3).

Several things fail today:

- Apps assume mobile data. Only 15% work offline (L2), yet only 37% of women use mobile internet (L13).
- Police apps see little use, and test calls swamp real alerts (L10).
- Apps focus on strangers (L5) and offer almost nothing for ongoing abuse by someone known.
- Commercial apps monetise location (L23).
- Automatic detection floods responders with false alarms (L21, L22).

| # | Who | When and where | What fails today | Shakti today | Evidence |
|---|---|---|---|---|---|
| U1 | Student or worker commuting by bus or metro | Evening, on the last mile between the stop and home | Poor lighting, empty streets, no mobile data, no app on the guardian's phone | Walk With Me, SMS SOS, map havens (online only), browser tracker | L14–L17, L13 |
| U2 | Woman taking a cab or auto alone | Night, on an unfamiliar route | Guardians do not know the vehicle details. Ride apps' own SOS depends on the platform. | Ride Safe sends the plate, driver and destination by SMS | L18. Harassment data for these modes are weak (see gaps above) |
| U3 | Married woman in an abusive household | Ongoing, at home, on a shared or monitored phone | No private way to document abuse. Rights (the DV Act, 181, Protection Officers) are unknown. Help-seeking is low. | Duress PIN and decoy, encrypted audio, 181 dial. **No documentation or safety-plan flow.** | L11, L12, L3, L5 |
| U4 | Someone being coerced to unlock or hand over the phone | Any time | The aggressor watches the screen | Duress PIN opens the decoy and silently sends an SOS | L3 |
| U5 | Woman in an area with weak signal | Rural or peri-urban areas, a basement, or a metro tunnel | GPS has no fix and SMS is queued | Last-known location with timestamp. Carrier SMS sends when signal returns. | L7 |
| U6 | Woman who cannot use the screen | During an assault, or with her hands occupied | A tap-only SOS is unusable | Power-button, shake and voice triggers (these vary by device) | L19, L21 |

---

## 3. Gap analysis compared with existing apps

The ratings below come from public listings and reporting, not hands-on testing. Treat anything marked UNVERIFIED as a lead to check.

| App | Strengths (fairly stated) | Weaknesses and limits | India fit | Where Shakti differs |
|---|---|---|---|---|
| **bSafe** | Mature product. Voice-activated SOS, live streaming, Follow Me and fake call ([App Store](https://apps.apple.com/us/app/id459709106)). | The best features are paid: Premium is $4.99 a month in the US, and voice SOS and streaming need Premium. Google Play rating about 2.7 (per a review site; **UNVERIFIED**). Streaming needs data. | Available. Pricing in India is UNVERIFIED. | Shakti is free and open source, works over offline SMS and has duress PIN and decoy. bSafe streams video live; Shakti does not. |
| **Life360** | Best-in-class family location sharing with large adoption (about 33M users in 2021). | Built for continuous family tracking, not crisis. Sold precise location data until 2021–22 (L23). Crash and SOS features sit in paid tiers (UNVERIFIED for India). | Not India-specific | Shakti shares location only during incidents. |
| **Noonlight** | Professional dispatch to 911 from a hold-to-release button. Integrations. | **US only** ([ProPrivacy](https://proprivacy.com/privacy-service/review/noonlight)). Some features are paid. | Not available | A professional dispatch model does not exist in India. The equivalent is 112. |
| **Google Personal Safety** | Built into many Android phones. Emergency SOS (five power presses), Emergency Sharing, Safety Check, Car Crash Detection ([Google help](https://support.google.com/android/answer/9319337?hl=en)). Crash detection reached Pixel phones in India in late 2023 ([Digit](https://www.digit.in/news/mobile-phones/google-pixel-car-crash-detection-now-available-in-india-heres-how-it-works.html)). | Needs Android 12 or later. SOS does not work in battery saver. Location sharing works only "in certain countries"; **availability in India is UNVERIFIED**. Needs a Google account. | Partial | Shakti has a safety check-in too (Walk With Me). Its unique pieces are the duress PIN, the decoy, Ride Safe, the guardian browser tracker without Google, and Indian helplines and guides. **Google Safety Check overlaps directly with Walk With Me. Do not compete on that.** |
| **112 India** (ERSS) | Official app connected to police. SHOUT alerts KYC-verified volunteers nearby ([112.gov.in](https://112.gov.in)). | 14.36 lakh downloads in about five years (L20). Coverage varies by state. Needs data and registration. | Native | Shakti dials 112 and does not replace it. It reaches the user's own circle, even offline. |
| **Raksha** (BJP-launched, 2014) | Holding a volume key for 3 seconds sends an alert even when the app is closed. Falls back to SMS without internet ([Business Standard 2014](https://www.business-standard.com/article/pti-stories/bjp-launches-raksha-app-for-women-s-safety-114031401198_1.html)). | **Current availability and maintenance UNVERIFIED.** "Raksha" names several unrelated apps. | Native | Similar SMS fallback. Shakti removed the volume trigger at the owner's request (`PRODUCT.md`). |
| **Himmat Plus** (Delhi Police) | SOS goes straight to the police control room with audio and video ([App Store](https://apps.apple.com/app/himmat-plus/id1337677961)). | Delhi only. Needs registration. Low genuine use; most calls were tests (L10). | Delhi only | Shakti works anywhere and goes to the user's own guardians. |
| **Safetipin / My Safetipin** | Unique audit data on lighting, walkpath and other factors in many cities (L16). Used in research (L15) and by city governments. | Focused on planning and auditing rather than emergencies. **Current consumer-app availability UNVERIFIED.** | Strong (Indian NGO) | Complementary. Shakti could adopt Safetipin-style factors (lighting, gender usage) in route scoring by using OSM tags. |
| **Circle of 6** | Simple friend-circle model with two-tap messages. Won the White House *Apps Against Abuse* challenge. | Low use in a feasibility study (L6). **Current status UNVERIFIED** (I could not confirm whether it is still live). | Weak | Shakti also includes everyday features that keep people using it (rides, check-ins, guides). |

**Shakti's real gaps** (from the comparison and the evidence):

1. **Nothing for ongoing domestic abuse** beyond the duress PIN and 181 dialling. No competitor above does this well either, so this is an open space.
2. **The map stops working offline.** The tile and Overpass sources are online-only, and the current tile host forbids offline use. See §6.
3. **No hands-free trigger that works offline.** `speech_to_text` relies on the platform recognizer, whose offline support varies by device (**UNVERIFIED** per device).
4. **No live video streaming.** This is deliberate: streaming needs data. Note it as a trade-off, not a bug.
5. **No independent field evidence** that Shakti works on real devices. This gap applies to every competitor too, but Shakti can publish its own data.

---

## 4. Recommended next main feature

### Primary: **Safe Home**, a private documentation and safety plan for domestic abuse

**Why this is the strongest choice**

- It addresses the largest recorded harm. Cruelty by a husband or relatives is 31.4% of recorded crimes against women (L11), and spousal violence affects 29.3% of women (L12).
- Help-seeking is about 13.5% (L12), so a private, low-friction first step has real value.
- It answers the critique of stranger-focused design (L5). It also addresses the main barrier women report, a partner monitoring the phone (L3), by building on Shakti's existing stealth, decoy and duress PIN.
- It is fully offline (L2, L13).
- No compared app offers it (§3).
- It is cheap. It reuses AES-256-GCM, the evidence vault, PDF export, PIN and biometrics, the decoy screen and the offline guides. It needs no new network path and works on API 24.

**Risks to manage**

- If an abuser discovers the journal, the user could be in more danger. Mitigations:
  - Hide the feature behind the existing stealth mode.
  - Never post notifications.
  - Use a neutral name in the launcher and recents.
  - Offer a quick-exit gesture that returns to the decoy.
- Legal claims need review. The feature must not claim that exports are admissible evidence.

**Short spec (v1)**

| Area | Requirement |
|---|---|
| Entry | Reachable only after a normal PIN unlock, via Settings → *Private journal* when stealth mode is on. The duress PIN never opens it and opens the decoy instead. No home-screen tile when stealth is on. |
| Journal entry | Date and time (editable, with the original creation time kept), free text, an incident type (physical, verbal, economic, sexual, threats, restriction of movement), an injury note, witnesses, and optional attachments: photos (new plugin `image_picker`, confined to `lib/data/**`) and existing vault audio. |
| Integrity | Each entry stores SHA-256 over (content, attachments, previous entry hash). This hash chain shows whether records were edited after the fact. Store it in Drift. Encrypt blobs with the vault's AES-GCM key held in `flutter_secure_storage`. |
| Safety plan | An offline checklist with a progress state: documents to copy (Aadhaar, bank, certificates), a go-bag, a trusted neighbour, a code word to send by SMS (reusing the check-in SMS path with a user-chosen innocuous text), and safe places. **Risk:** when an app that is not the default SMS app sends through `SmsManager`, Android writes the message into the shared SMS provider, so it appears in the Messages app's sent list ([Android Developers, KitKat SMS changes](https://android-developers.googleblog.com/2013/10/getting-your-sms-apps-ready-for-kitkat.html); behaviour on current Android versions **UNVERIFIED**). A non-default app also cannot delete it. This applies to **every** Shakti SOS and check-in SMS, including in stealth mode. Mitigations: warn the user plainly, default the code word to text that reads as ordinary chat, and let the user choose which contact receives it. |
| Know your rights (offline) | Explains the Protection of Women from Domestic Violence Act 2005: Protection Officers, protection and residence orders, the 181 Women Helpline, and One Stop Centres (Sakhi). Uses the existing Guides engine. The details of these schemes are from general knowledge and were **not checked against primary sources** (India Code, MWCD) for this report (**UNVERIFIED**). **Legal text needs review by a lawyer or NGO before release.** |
| Export | A PIN-gated PDF ("chronology of incidents") with hashes printed per entry, shared only when the user asks (`share_plus`). The PDF footer states that it is "a personal record, not an official complaint". Whether it satisfies electronic-records certification under the Bharatiya Sakshya Adhiniyam 2023 is **UNVERIFIED; get a legal opinion**. |
| Escalation | Any journal screen has one tap to 181, 112 or 1091, plus the standard SOS. Nothing is ever sent automatically. |
| Quick exit | A back gesture or three taps on the title returns to the decoy notes screen. Set `FLAG_SECURE` while the journal is shown. It blocks screenshots and blanks the recents thumbnail, but it does **not** remove the app from recents. It needs a small platform hook in `lib/data/**`. |
| Architecture | Pure-Dart domain logic for the entry model and hash-chain verifier in `lib/domain/**`. A Drift table and file store in `lib/data/**`. Providers wired through `lib/core/di/providers.dart`. Hand-written `Notifier`s. Tests cover the hash-chain verifier, the PIN gate and the decoy bypass. |
| Success metric | Opt-in, local-only counters: journals started and plans with at least 3 items done. No analytics leave the phone. Run qualitative testing with a partner NGO. |

### Alternate 1: **Offline City Safety Pack**

A downloadable pack for one city, shown on the map without data, containing:

- vector map tiles,
- havens (police, hospitals, 24/7 pharmacies), from an Overpass snapshot,
- lighting hints from OSM `lit=*` and `highway=street_lamp`.

**Evidence:** only 15% of apps work offline (L2). Risk is concentrated on the walk to transit (L17). Lighting is the strongest factor in perceived safety (L16). Route safety drives women's life choices (L15).

**Feasibility:** a migration away from `tile.openstreetmap.org` is needed anyway (§6), so this rides on that work. OpenFreeMap allows offline downloads of up to 3,000 tiles and 50 MB, and its tiles stop at zoom 14. A Bengaluru-sized area is about 450 tiles. Whether it fits under 50 MB is unchecked (see §6.5). Offline routing is out of scope for v1. The pack shows the nearest open haven with straight-line distance and a compass, and caches the last online route.

**Short spec:**

- A city picker downloads the tile region, a havens JSON, and a lighting layer.
- The pack date is shown, with a staleness warning after 90 days.
- Havens include call buttons.
- Total storage stays under 60 MB per city.

### Alternate 2: **On-device distress-sound trigger (opt-in)**

During Walk With Me or Ride Safe only, listen on-device for a scream, shout or user keyword. A match starts the **existing countdown**. It never sends directly and never calls 112.

**Evidence:** apps need hands-free triggers (U6), and the Rahman authors recommend AI threat detection (L2). But false alarms are a serious cost (L21, L22), so this cannot be a main feature that sends alerts by itself.

**Spec:**

- The stack in §5.
- A foreground-service notification while listening (Android requires one).
- Audio is processed in memory and never stored unless an SOS starts.
- A per-session battery estimate.
- A sensitivity setting.
- A mandatory tuning period in which detections are logged locally but trigger nothing.

---

## 5. On-device AI for safety

**Constraints from the codebase:**

- minSdk 24 (`app/android/app/build.gradle.kts`).
- Plugins only in `lib/data/**`.
- The SOS path must never wait on the network.
- Low-end Android phones are the target.

### 5.1 Audio-event detection (screams, shouts, breaking glass)

| Model | Licence | Size and compute | Runtime | Flutter path | Accuracy caveats |
|---|---|---|---|---|---|
| **YAMNet** (Google) | Apache-2.0 for the [tensorflow/models](https://github.com/tensorflow/models/tree/master/research/audioset/yamnet) repo (**licence for the hosted `.tflite` not re-checked; UNVERIFIED**) | About **3.7M** parameters and 521 AudioSet classes, including *Screaming*, *Shout*, *Yell*, *Crying* and *Glass*. About 69.2M multiplies per 0.96 s frame. MediaPipe reports **12.29 ms** CPU latency on a Pixel 6 ([MediaPipe Audio Classifier](https://developers.google.com/edge/mediapipe/solutions/audio/audio_classifier)). | TFLite / LiteRT, or the MediaPipe Tasks audio classifier | [`tflite_flutter`](https://pub.dev/packages/tflite_flutter) 0.12.1 (verified publisher tensorflow.org, Apache-2.0). It is **13 months since its last release** and its helper library is deprecated. Alternatively, call MediaPipe Tasks Audio through a small Kotlin platform channel. | Balanced mAP is **0.306** on AudioSet eval. AudioSet "Screaming" includes play and excitement. Expect many false positives from TV, children, cricket crowds and festivals. Six classes, including gendered speech, were removed for fairness. |
| **PANNs** CNN14 and variants (Kong et al., 2020) | MIT code ([repo](https://github.com/qiuqiangkong/audioset_tagging_cnn)). Checkpoints on Zenodo; **weights licence UNVERIFIED**. | CNN14 mAP 0.431 and Cnn14_16k 0.438 ([arXiv 1912.10211](https://arxiv.org/abs/1912.10211)). CNN14 is large, roughly 80M parameters (**UNVERIFIED**; the parameter count is not on the pages I read). The paper also has MobileNet variants (**figures UNVERIFIED**). | PyTorch, exportable to ONNX | ONNX Runtime Mobile through `sherpa_onnx`, or the stale [`onnxruntime`](https://pub.dev/packages/onnxruntime) package (1.4.1, two years old, unverified uploader) | More accurate than YAMNet but too heavy for always-on use on a low-end phone. Better suited to offline fine-tuning or distillation of a small student model. |
| **sherpa-onnx audio tagging** (k2-fsa) | Apache-2.0 ([repo](https://github.com/k2-fsa/sherpa-onnx)) | Model `sherpa-onnx-zipformer-small-audio-tagging-2024-04-15` ([docs](https://k2-fsa.github.io/sherpa/onnx/audio-tagging/index.html)). **Training data, size and mAP UNVERIFIED** (the docs page I read did not state them). | ONNX Runtime, bundled | [`sherpa_onnx`](https://pub.dev/packages/sherpa_onnx) 2.0.4, Apache-2.0, Android, iOS, web and desktop. Actively released, but the publisher is **unverified**. | Same domain-shift risk. Benchmark it against YAMNet on Indian street audio before choosing. |

**Women-specific datasets.** A Mendeley set has about 19,375 one-second clips labelled "woman or child in danger" vs "normal" ([Mendeley](https://data.mendeley.com/datasets/gfvsdtnf3v)). Its labels look inconsistent, and its licence is UNVERIFIED. Academic scream detectors report about 96% accuracy on curated clips ([IEEE Access 2024 via DOAJ](https://doaj.org/article/8c6f7c1eb30a459d8421c3cca8b024ef)), but none reports field false-alarm rates. **Treat every published accuracy figure as an upper bound.**

### 5.2 Speech and text distress detection (English, Hindi, Kannada)

| Component | Option | Licence | Size | Notes |
|---|---|---|---|---|
| Offline keyword spotting ("bachao", "help", "kaapadi", a custom phrase) | `sherpa_onnx` KWS (open-vocabulary keywords on a Zipformer transducer) | Apache-2.0 | Small (**UNVERIFIED** per model) | **Best fit.** It replaces the platform-dependent `speech_to_text` for the trigger phrase, and works fully offline. Kannada and Hindi keyword quality is **UNVERIFIED**, because available KWS models are mostly English and Chinese. Test with transliterated or phonetic keywords. |
| Offline Hindi ASR | Vosk `vosk-model-small-hi-0.22` | Apache-2.0 | **42 MB**, WER 20.9–24.7% ([Vosk models](https://alphacephei.com/vosk/models)) | **Vosk has no Kannada model.** |
| Indic ASR, 22 languages including Kannada | AI4Bharat IndicConformer 600M multilingual | MIT ([HF](https://huggingface.co/ai4bharat/indic-conformer-600m-multilingual)), gated download | 600M parameters | Too large for always-on use on a phone. Possible as a server-side or batch transcriber of evidence. |
| Multilingual ASR | OpenAI Whisper tiny or base | MIT ([repo](https://github.com/openai/whisper)) | 39M / 74M parameters | Hindi and Kannada quality "varies widely" and is low for Kannada (**UNVERIFIED** numbers). Not real-time on low-end phones. |
| Text distress classifier | Fine-tune **MuRIL** (BERT-base, 17 Indian languages including Kannada, trained on transliterated text) | Apache-2.0 ([HF](https://huggingface.co/google/muril-base-cased)) | BERT-base class (**exact size UNVERIFIED**) | **No off-the-shelf Hindi or Kannada distress classifier exists** that I could find. This would need a labelled dataset and an ethics review. For now, keep the current fuzzy lexicon in `lib/domain`, which is transparent, testable and offline. |

### 5.3 Fall and struggle detection from the IMU

- **I found no open, licence-clean, phone-trained model.** SisFall, the common benchmark, was reportedly recorded on a waist-worn custom device rather than a phone (from a search summary of [this paper](https://par.nsf.gov/servlets/purl/10165816); **UNVERIFIED**). Its licence is UNVERIFIED. The SisFall authors' own follow-up used a waist-belt accelerometer (L22).
- These are two separate findings, not one model's results:
  - In L22, 99.28% sensitivity in lab cross-validation sat alongside **about one false alarm per 10 hours** of real wear, with no real falls observed.
  - In a smartwatch study, personalised models' real-world accuracy ranged from 70% to 95% across three subjects ([SmartFall](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC6210545/)).
- **Recommendation:** extend the existing shake filter in `lib/domain` with a rule-based **free-fall → impact → stillness** detector, at thresholds from the literature. It only *offers* the SOS countdown with a loud cancel prompt. Collect opt-in, on-device data before considering a learned model.

### 5.4 Small on-device LLMs (for FIR-draft help and offline AI Guard)

| Model | Licence | Size on phone | Realistic performance | Notes |
|---|---|---|---|---|
| **Gemma 4 E2B** (April 2026) | **Apache-2.0** ([LiteRT-LM model page](https://developers.google.com/edge/litert-lm/models/gemma-4), [Google blog](https://blog.google/innovation-and-ai/technology/developers-tools/gemma-4/)) | **2.58 GB** | Samsung S26 Ultra: CPU 47 tok/s decode with 1.7 GB peak; GPU 52 tok/s | The best licence of the group. Too large for 3–4 GB RAM phones. Has audio input (per the Google blog). |
| **Gemma 3 1B** | **Gemma Terms of Use**: custom, not OSI-approved, with a prohibited-use policy, gated ([HF](https://huggingface.co/litert-community/Gemma3-1B-IT)) | 529 MB (int4 QAT) | S24 Ultra CPU int4: 47–55 tok/s decode, about 1.0–1.1 GB RAM | Small enough. How the Gemma terms interact with Shakti's Apache-2.0 distribution has not been legally reviewed (**UNVERIFIED**). Redistributing the weights brings Gemma's terms with them, so download at runtime instead of bundling. |
| **Llama 3.2 1B** (quantized) | **Llama 3.2 Community License**: "Built with Llama" attribution, 700M MAU clause, acceptable-use policy ([HF](https://huggingface.co/meta-llama/Llama-3.2-1B)) | About 1.1 GB (SpinQuant) | OnePlus 12 via ExecuTorch: about 50 tok/s, 1.9 GB RSS | Hindi is officially supported but is its weakest language (MMLU 33.5). |
| **Qwen3 0.6B** | **Apache-2.0** ([HF](https://huggingface.co/Qwen/Qwen3-0.6B)) | About 0.4–0.5 GB at 4-bit (**UNVERIFIED**) | No phone benchmark read | Claims more than 100 languages. **Hindi and Kannada quality UNVERIFIED.** |
| **Phi-4-mini / Phi-3.5-mini** (3.8B) | MIT (**UNVERIFIED**; licence page not re-read for this report) | More than 2 GB at 4-bit | Slow on mid-range phones | Too big for Shakti's target devices. |

**Flutter runtime for LLMs.** [`flutter_edge_ai`](https://pub.dev/packages/flutter_edge_ai) 2.8.0 is the successor to `flutter_gemma`. It is MIT-licensed and supports LiteRT-LM, MediaPipe, ONNX and llama.cpp engines. Its **LiteRT path needs minSdk 30 and arm64 only**, which conflicts with Shakti's minSdk 24. Its MediaPipe `.task` path, which also covers armeabi-v7a, is "maintenance-only upstream". Adding the plugin may force a manifest minSdk change (**UNVERIFIED**; test the manifest merge).

### 5.5 Recommended concrete stack

1. **Audio runtime:** `sherpa_onnx`, wrapped in `lib/data/audio/` behind a pure-Dart `DistressAudioDetector` interface in `lib/domain`. It provides:
   - **Silero VAD**, which gates everything else and saves battery,
   - **keyword spotting** for the user's phrase, replacing the voice trigger's dependence on the platform recognizer,
   - **audio tagging** for scream and shout classes.
2. **Benchmark gate:** before release, compare sherpa's tagger with **YAMNet via `tflite_flutter`** on at least 2 hours of recorded Indian street, bus and home audio. Measure false alarms per hour. **Ship only if the rate is at most 1 per 8 hours of listening at the default threshold.** Every detection goes through the existing countdown.
3. **IMU:** a rule-based detector in the domain layer, offer-only.
4. **Text:** keep the existing lexicon. Collect an ethically sourced corpus before attempting MuRIL.
**minSdk check.** I read each plugin's `android/build.gradle` on its default branch; release tags were not checked:

| Plugin | Declared minSdk | Source |
|---|---|---|
| `sherpa_onnx` | 21 | [sherpa_onnx_android](https://github.com/k2-fsa/sherpa-onnx/blob/master/flutter/sherpa_onnx_android/android/build.gradle) |
| `tflite_flutter` | 19 | [flutter-tflite](https://github.com/tensorflow/flutter-tflite/blob/main/android/build.gradle) |
| `maplibre_gl` | 24, on MapLibre Native Android 13.7.1 | [maplibre_gl](https://github.com/maplibre/flutter-maplibre-gl/blob/main/maplibre_gl/android/build.gradle) |
| `image_picker_android` | 24 | [image_picker_android](https://github.com/flutter/packages/blob/main/packages/image_picker/image_picker_android/android/build.gradle.kts) |

All four are compatible with Shakti's minSdk 24. `flutter_edge_ai`'s LiteRT path (API 30) is the only conflict found.

5. **LLM:** **not in 2.x.** Keep the server AI and the offline template FIR. Revisit when an API-24-compatible runtime exists, or when minSdk rises. At that point, offer **Gemma 4 E2B** (Apache-2.0) as an optional download on arm64 devices with at least 6 GB RAM, with a runtime gate.

---

## 6. Map stack

**The current stack:**

- `flutter_map` 8 with raster tiles from `tile.openstreetmap.org` (`map_basemap.dart`),
- Overpass for havens,
- Nominatim for reverse geocoding,
- FOSSGIS OSRM `routed-foot` for routing.

**A compliance problem to fix regardless of anything else.** The OSMF tile policy says:

- "**Offline use is not permitted** on tile.openstreetmap.org."
- Access "may be blocked without notice".
- There is "no SLA".
- Apps must send a distinct User-Agent.

Source: [OSMF tile policy](https://operations.osmfoundation.org/policies/tiles/). Shakti sets `userAgentPackageName`, which is good. But a safety app should not rely on a donated service that forbids offline use and can block it at any time.

### 6.1 Basemap options

| Option | Licence and cost | Limits | Offline | Notes |
|---|---|---|---|---|
| **Current**: flutter_map + OSM raster | Free, donated | Heavy use discouraged, blockable, no offline ([policy](https://operations.osmfoundation.org/policies/tiles/)) | **Forbidden** | Easy, but not durable. |
| **OpenFreeMap** vector tiles | MIT project, OSM data under ODbL. **Free, no API key, commercial use allowed** ([openfreemap.org](https://openfreemap.org/)) | "No limits on map views or requests". Offline downloads up to **3,000 tiles / 50 MB**, at most 4 parallel requests, with a unique User-Agent. | Yes, within those limits | Donation-funded. Styles: Liberty, Positron, Bright, Dark. Weekly PMTiles and MBTiles planet files for self-hosting. |
| **Protomaps PMTiles** (self-hosted) | Tools are open source. Basemap is ODbL, attribution required ([docs](https://docs.protomaps.com/basemaps/downloads)) | Your own storage and CDN cost only. The planet file is about 120 GB, so extract a state or city with `pmtiles extract --maxzoom`. | **Yes, fully.** Ship a city `.pmtiles` file. | Daily builds. Needs PMTiles support in the client (see below). |
| **MapTiler Cloud** free tier | Proprietary service | 5k map sessions and 100k requests a month. "Personal or non-commercial use". Logo required ([pricing](https://www.maptiler.com/cloud/pricing/)) | Not stated | Outgrown quickly. Not recommended. |
| **Indian commercial** (Mappls / MapmyIndia) | Proprietary | Not researched | — | Would solve boundary compliance. Licence and price are **UNVERIFIED**. |

### 6.2 Flutter renderer

| Package | Status (December 2026) | Fit |
|---|---|---|
| [`maplibre_gl`](https://pub.dev/packages/maplibre_gl) 0.28.1 | maplibre.org (verified), BSD-3, about 199k downloads. Android, iOS and web. **Offline region download on Android and iOS.** | **Recommended.** The mature API with an offline-region manager. Uses a platform view, so test how glass overlays and `BackdropFilter` behave on top of it. |
| [`maplibre`](https://pub.dev/packages/maplibre) 0.4.1 | maplibre.org, BSD-3, pre-1.0. Android GL ES 3 or Vulkan. Supports offline regions and offline routes. | A promising successor. Re-evaluate at 1.0. |
| `flutter_map` + [`vector_map_tiles`](https://pub.dev/packages/vector_map_tiles) | Stable 8.0.0 is **two years old and depends on flutter_map ^7**. 10.0.0-beta exists. PMTiles support is in a separate package. | The smallest migration, but blocked on a beta for flutter_map 8. Dart-side rendering is slower than native GL (not benchmarked here). |

MapLibre Native support for a `pmtiles://` source is **UNVERIFIED** for the Android version that `maplibre_gl` 0.28.1 bundles. If it is missing, serve the extract through OpenFreeMap-style offline regions, or convert it to MBTiles.

### 6.3 Geocoding and routing

| Service | Licence | Usage limits | Recommendation |
|---|---|---|---|
| **Nominatim** (OSMF) | GPL-2.0 software (**UNVERIFIED**; not re-read), ODbL data | **1 request per second maximum. Autocomplete forbidden.** Results must be cached. Apps must be able to turn it off without an update ([policy](https://operations.osmfoundation.org/policies/nominatim/)) | Keep for reverse geocoding only, with an on-device cache and a remote kill switch, for example a Supabase config flag. |
| **Photon** (komoot) | Apache-2.0 ([repo](https://github.com/komoot/photon)) | Public instance for "very occasional" use only. Self-hosting the whole planet needs about 95 GB of disk and 64 GB RAM. An India-only extract needs much less (**UNVERIFIED** size). | Use for **search-as-you-type** (it supports it). Self-host an India extract if usage grows. |
| **Pelias** | MIT (**UNVERIFIED**; not re-read) | Self-host, heavier operations | Not needed at Shakti's scale. |
| **OSRM** (FOSSGIS `routing.openstreetmap.de`) | BSD-2 software (**UNVERIFIED**; not re-read) | **1 request per second, no heavy use**, attribution and a "fix the map" link required ([about](https://routing.openstreetmap.de/about.html)) | Fine for alpha. Shakti already shows the attribution. |
| **Valhalla** | MIT (**UNVERIFIED**; not re-read) | Self-host | **Best long-term choice**: dynamic costing (for example, preferring `lit=yes` ways), small tile-based graphs, and on-device builds exist (**UNVERIFIED** for Flutter). |
| **GraphHopper** | Engine Apache-2.0 (**UNVERIFIED**; not re-read). Hosted free plan: 500 credits a day, **non-commercial only** ([pricing](https://www.graphhopper.com/pricing/)) | — | Self-host only. |

### 6.4 India data quality and legal constraint

- **OSM coverage in Indian cities** is broadly usable for roads and major points of interest. Coverage of streetlights (`lit=*`) and opening hours is patchy. These are my observations, **UNVERIFIED** with a formal study. Haven results therefore depend on community mapping. Keep the "fix the map" link.
- **Boundary depiction is a legal risk.** India penalises incorrect depiction of its external boundaries. Survey of India has issued notices over apps' maps of J&K and Ladakh, and in April 2025 MeitY and Survey of India directed Google to remove the app *Ablo* from Play for this reason (as reported) ([Telangana Today](https://telanganatoday.com/govt-orders-google-to-remove-chinese-app-ablo-for-showing-wrong-map-of-india), [Inc42](https://inc42.com/buzz/govt-sends-notice-to-google-over-incorrect-depiction-of-indias-maps-on-apps)). Google serves India-specific tiles. OSM-derived styles show OSM's on-the-ground boundaries. **Mitigation:** hide country boundary layers in the MapLibre style. Shakti only needs street-level maps. Get advice before showing national borders. The precise rules under the 2021 geospatial guidelines are **UNVERIFIED** for apps.

### 6.5 Recommendation

1. **Now (2.1):** switch to **`maplibre_gl` + the OpenFreeMap Liberty or Positron style**, with admin-boundary layers removed. Keep Overpass, Nominatim (reverse, cached, kill-switch) and FOSSGIS OSRM.
2. **Offline (Alternate 1):** use offline regions within OpenFreeMap's limits.
   - **Tile count.** OpenFreeMap's TileJSON reports **maxzoom 14** ([tiles.openfreemap.org/planet](https://tiles.openfreemap.org/planet)); MapLibre overzooms beyond that. Bengaluru at roughly 40 × 40 km is about 18 × 18 ≈ 324 tiles at zoom 14, plus about 120 for zooms 10–13. That totals **about 450 tiles**, well under 3,000. This is my own calculation.
   - **Size cap.** The **50 MB limit is unchecked**: dense zoom-14 vector tiles could exceed it. Measure a real download.
   - **Request policy.** OpenFreeMap also requires at most 4 parallel requests and a unique User-Agent. Whether `maplibre_gl`'s offline downloader can be configured to meet both is **UNVERIFIED**. If it cannot, download through a Dart-side downloader into MBTiles, or use a self-hosted Protomaps extract.
   - **Havens.** Store them as a bundled JSON snapshot.
3. **Scale:** self-host Protomaps city extracts and Photon India on a small VM or CDN. Move routing to self-hosted Valhalla with a lighting-aware pedestrian costing.

---

## 7. Flutter liquid-glass libraries

**What Shakti has today.** `app/shaders/liquid_glass.frag` and `lib/core/widgets/glass_refraction.dart` implement a signed-distance rounded-rectangle refraction rim plus a 5×5 Gaussian blur, through `ImageFilter.shader`. The design has several good properties:

- It falls back to `ImageFilter.blur` when shader filters are unsupported or fail to load.
- It turns off the lens for **reduced motion**.
- It bypasses glass entirely for **high contrast and accessible navigation**.
- It handles Impeller's GLES texture flip.
- It is about 70 lines, with no dependency.

| Package | Version and status | Approach | Android and Impeller | Verdict |
|---|---|---|---|---|
| [`liquid_glass_renderer`](https://pub.dev/packages/liquid_glass_renderer) | 1.0.0-dev.3 (prerelease), whynotmake.it, Apache-2.0, 914 likes | SDF shapes with true refraction and merging blobs | Full glass **requires Impeller + Flutter GPU (preview)** and Flutter ≥3.47. Otherwise it falls back to "FakeGlass". Limits: "**Experimental: not yet battle-tested in production**", "at most 16 shapes per layer", one corner radius per shape, and children are never refracted. Android surfaces are 8-bit, so glints are SDR. | The most faithful look, but the most risk. Not for a safety app's core controls yet. |
| [`cupertino_liquid_glass`](https://pub.dev/packages/cupertino_liquid_glass) | 0.9.0, erenium.tech, MIT, 10 likes | Pure Dart: `BackdropFilter` blur, a `CustomPainter` rim and spring physics | Works on Skia and Impeller. Recommends lower blur on old devices. | Close to what Shakti already has. Little to gain. |
| `prism_glass`, `uikit_liquid_glass`, `flutter_liquid_glass_kit`, `liquid_glass_native`, `ios_liquid_glass_effect` ([search listing](https://pub.dev/packages/prism_glass)) | Mostly 0.x or alpha | **Native UIGlassEffect on iOS 26**, with a shader or Dart fallback elsewhere | On Android they all fall back to a Flutter approximation | Irrelevant to an Android-only app. Details **UNVERIFIED** beyond pub.dev listings. |
| `flutter_liquid_glass_widgets` | 0.0.1 | Shader widgets | — | Too immature. |

**Recommendation: keep the in-house shader.** It is small, accessible-by-design, follows `ShaktiMotion.reduced`, and keeps emergency surfaces solid, as `PRODUCT.md` requires. No package adds value on Android that would justify a preview-API dependency.

Two follow-ups:

1. **Profile on a low-end device**, for example an Android Go phone or a Mali-G52-class GPU, using `flutter run --profile` and frame timing. The 25-texture-sample-per-pixel cost has **not been measured on device**. The shader's own comment says the same. If frames drop, drop to a 3×3 kernel or a separable two-pass blur.
2. **Revisit `liquid_glass_renderer` when it reaches 1.0 and Flutter GPU is stable.** If adopted, use it only for decorative surfaces, never for SOS controls.

---

## Appendix A: source list by section

- **Literature:**
  - [Eisenhut 2020](https://pmc.ncbi.nlm.nih.gov/articles/PMC7204921/)
  - [Rahman 2025](https://formative.jmir.org/2025/1/e66247)
  - [Doria 2021](https://pmc.ncbi.nlm.nih.gov/articles/PMC8719390/)
  - [Maxwell 2020](https://eld.bl.uk/catalog/100095855286_0x000001)
  - [Bivens & Hasinoff 2018](https://tandf.figshare.com/articles/Rape_is_there_an_app_for_that_An_empirical_analysis_of_the_features_of_anti-rape_apps/4856081)
  - [Circle of 6 feasibility 2018](https://informahealthcare.com/doi/abs/10.1080/07448481.2018.1446439)
  - [Amnesty 2015](https://www.amnesty.org/en/latest/campaigns/2015/07/panic-button-one-year-on/)
  - [JIKM 2024](https://www.ebsco.com/articles/business-and-management/ca094bf0-875d-5378-bdd2-b2b187dc95bf/freedom-from-feardom-harnessing-women-empowerment-through-personal-safety-mobile-applications)
  - [CIS 2016](https://cis-india.org/raw/evaluating-safety-buttons-on-mobile-devices-preview)
  - [Transport Scotland review](https://transport.gov.scot/publication/there-s-an-app-for-that-women-s-safety-on-public-transport-in-scotland/ethical-issues)
- **India data:**
  - [NCRB 2022 (Business Standard)](https://business-standard.com/india-news/crime-against-women-up-4-in-2022-delhi-most-unsafe-metro-city-ncrb-123120400389_1.html)
  - [NCRB 2023 (Deccan Herald)](https://www.deccanherald.com/india/india-records-close-45-lakh-crimes-against-women-in-2023-ncrb-report-3748058)
  - [NFHS-5 help-seeking](https://link.springer.com/10.1186/s12889-022-14650-3)
  - [NFHS-5 phones](https://www.downtoearth.org.in/economy/what-does-nfhs-5-data-tell-us-about-state-of-women-empowerment-in-india-80920)
  - [GSMA 2024](https://www.gsma.com/r/gender-gap-2024/)
  - [Jagori/UN Women via KTH](https://www.sakraplatser.abe.kth.se/wp-content/uploads/sites/60/2020/07/10.4324_9780429352775-16.pdf)
  - [Borker 2021](https://documents1.worldbank.org/curated/en/723631626710146405/pdf/Safety-First-Perceived-Risk-of-Street-Harassment-and-Educational-Choices-of-Women.pdf)
  - [Safetipin 2016](https://safetipin.com/wp-content/uploads/2020/01/Comparative-Analysis-Report-on-Safety-Audits-in-Delhi-Bogota-Nairobi_Safetipin_2016.pdf)
  - [CEQUIN 2026](https://yourstory.com/herstory/2026/11/nearly-9-in-10-women-girls-feel-unsafe-walking-metro-bus-stops-delhi-study)
  - [Ola Mobility](https://www.business-standard.com/article/news-ians/only-9-women-feel-indian-public-transport-is-very-safe-119030700759_1.html)
  - [DoT panic button](https://techcrunch.com/2016/04/27/india-panic-button/)
  - [AOSP emergency affordance](https://source.android.com/docs/core/connect/emergency-affordance)
  - [ERSS Rajya Sabha](https://rsdebate.nic.in/bitstream/123456789/745509/1/PQ_262_20122023_S192_p96_p97.pdf)
  - [Himmat Lok Sabha](https://eparlib.nic.in/bitstream/123456789/658440/1/13138.pdf)
- **False alarms and privacy:**
  - [Apple crash detection](https://www.macrumors.com/2023/01/14/apple-feedback-on-false-911-calls/)
  - [Real-life fall detection](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC5948550/)
  - [SmartFall](https://www.ncbi.nlm.nih.gov/pmc/articles/PMC6210545/)
  - [Life360 / The Markup](https://themarkup.org/privacy/2021/12/06/the-popular-family-safety-app-life360-is-selling-precise-location-data-on-its-tens-of-millions-of-user)
- **AI:**
  - [YAMNet](https://github.com/tensorflow/models/tree/master/research/audioset/yamnet)
  - [MediaPipe Audio Classifier](https://developers.google.com/edge/mediapipe/solutions/audio/audio_classifier)
  - [PANNs](https://github.com/qiuqiangkong/audioset_tagging_cnn)
  - [sherpa-onnx](https://github.com/k2-fsa/sherpa-onnx)
  - [sherpa_onnx pub](https://pub.dev/packages/sherpa_onnx)
  - [tflite_flutter](https://pub.dev/packages/tflite_flutter)
  - [onnxruntime pub](https://pub.dev/packages/onnxruntime)
  - [Vosk models](https://alphacephei.com/vosk/models)
  - [IndicConformer](https://huggingface.co/ai4bharat/indic-conformer-600m-multilingual)
  - [MuRIL](https://huggingface.co/google/muril-base-cased)
  - [Whisper](https://github.com/openai/whisper)
  - [Gemma 4 LiteRT-LM](https://developers.google.com/edge/litert-lm/models/gemma-4)
  - [Gemma 3 1B LiteRT](https://huggingface.co/litert-community/Gemma3-1B-IT)
  - [Llama 3.2 1B](https://huggingface.co/meta-llama/Llama-3.2-1B)
  - [Qwen3 0.6B](https://huggingface.co/Qwen/Qwen3-0.6B)
  - [flutter_edge_ai](https://pub.dev/packages/flutter_edge_ai)
  - [Mendeley danger audio](https://data.mendeley.com/datasets/gfvsdtnf3v)
- **Maps:**
  - [OSMF tile policy](https://operations.osmfoundation.org/policies/tiles/)
  - [Nominatim policy](https://operations.osmfoundation.org/policies/nominatim/)
  - [FOSSGIS routing](https://routing.openstreetmap.de/about.html)
  - [OpenFreeMap](https://openfreemap.org/)
  - [Protomaps](https://docs.protomaps.com/basemaps/downloads)
  - [MapTiler pricing](https://www.maptiler.com/cloud/pricing/)
  - [GraphHopper pricing](https://www.graphhopper.com/pricing/)
  - [Photon](https://github.com/komoot/photon)
  - [maplibre_gl](https://pub.dev/packages/maplibre_gl)
  - [maplibre](https://pub.dev/packages/maplibre)
  - [vector_map_tiles](https://pub.dev/packages/vector_map_tiles)
  - [Ablo takedown](https://telanganatoday.com/govt-orders-google-to-remove-chinese-app-ablo-for-showing-wrong-map-of-india)
- **Glass:**
  - [liquid_glass_renderer](https://pub.dev/packages/liquid_glass_renderer)
  - [cupertino_liquid_glass](https://pub.dev/packages/cupertino_liquid_glass)
  - [prism_glass](https://pub.dev/packages/prism_glass)
- **Competitors:**
  - [bSafe](https://apps.apple.com/us/app/id459709106)
  - [Noonlight review](https://proprivacy.com/privacy-service/review/noonlight)
  - [Google Personal Safety](https://support.google.com/android/answer/9319337?hl=en)
  - [Pixel crash detection India](https://www.digit.in/news/mobile-phones/google-pixel-car-crash-detection-now-available-in-india-heres-how-it-works.html)
  - [112 India](https://112.gov.in)
  - [Raksha 2014](https://www.business-standard.com/article/pti-stories/bjp-launches-raksha-app-for-women-s-safety-114031401198_1.html)
  - [Himmat Plus](https://apps.apple.com/app/himmat-plus/id1337677961)

## Appendix B: what this research did not do

- No hands-on testing of competitor apps. No device benchmarks of any model or of the glass shader.
- No legal review. The DV Act content, export admissibility and boundary rules all need a lawyer.
- Several primary documents could not be opened: the CEQUIN report, the Himmat Lok Sabha PDF, and the Circle of 6 abstract. Their figures are marked [S].
