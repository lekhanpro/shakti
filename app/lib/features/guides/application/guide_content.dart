/// Offline safety guides. Plain const data so it ships with the app and
/// works without a network. General information only, not legal advice.
library;

class SafetyGuide {
  const SafetyGuide({
    required this.id,
    required this.title,
    required this.summary,
    required this.tips,
    this.keywords = const [],
  });

  final String id;
  final String title;
  final String summary;
  final List<String> tips;

  /// Extra search terms that do not appear in the text.
  final List<String> keywords;

  /// Case-insensitive match against title, summary, tips and keywords.
  bool matches(String query) {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return true;
    return [title, summary, ...tips, ...keywords].any(
      (s) => s.toLowerCase().contains(q),
    );
  }
}

const guidesDisclaimer =
    'These guides are general safety information, not legal advice. Laws and '
    'procedures can change. In danger, call 112.';

const safetyGuides = <SafetyGuide>[
  SafetyGuide(
    id: 'ride',
    title: 'Ride and cab safety',
    summary: 'Check the vehicle before you get in and let someone know.',
    keywords: ['cab', 'taxi', 'auto', 'uber', 'ola', 'driver', 'plate'],
    tips: [
      'Match the number plate, car model and driver photo with the app before you open the door.',
      'Ask the driver to say your name first instead of telling them who you are.',
      'Use Ride safe in Shakti to send the plate and your destination to your circle.',
      'Sit behind the driver, keep the child lock in mind and keep your phone in your hand.',
      'Share the live trip from the ride app with someone you trust.',
      'If the driver changes the route or stops somewhere you did not agree to, ask to stop in a busy, lit place and get out.',
      'Trust your instinct. You can cancel the ride at any time.',
    ],
  ),
  SafetyGuide(
    id: 'walking',
    title: 'Walking alone at night',
    summary: 'Stay visible, stay reachable and keep your hands free.',
    keywords: ['night', 'street', 'dark', 'alone', 'walk'],
    tips: [
      'Plan a route along main roads with lights, shops and people, even if it is longer.',
      'Start Walk With Me so an SOS goes out if you do not check in on time.',
      'Keep one earphone out, or none, so you can hear what is around you.',
      'Walk confidently, facing oncoming traffic, and keep keys or phone ready.',
      'Know the open places on the way, such as pharmacies, hospitals, petrol pumps and police stations.',
      'If something feels wrong, cross the road, change direction or walk into an open shop.',
    ],
  ),
  SafetyGuide(
    id: 'transit',
    title: 'Public transport',
    summary: 'Choose where you stand and sit, and know how to get help.',
    keywords: ['bus', 'metro', 'train', 'station', 'harassment', 'crowd'],
    tips: [
      'Use the ladies coach or seats where available, or sit near the driver or conductor.',
      'Wait in the lit, busy part of the platform or bus stop, near staff or cameras.',
      'If someone touches or harasses you, say it loudly and clearly. Others often step in.',
      'Tell the conductor, driver or station staff. Note the bus or coach number and the time.',
      'Avoid empty coaches late at night; move to one with other passengers.',
      'Keep your circle updated with an I am safe check-in when you reach.',
    ],
  ),
  SafetyGuide(
    id: 'followed',
    title: 'If someone follows you',
    summary: 'Do not go home. Go towards people and light.',
    keywords: ['follow', 'stalk', 'stalker', 'chase', 'danger'],
    tips: [
      'Do not lead the person to your home. Go to a busy shop, restaurant, hospital or police station.',
      'Cross the road or change direction to confirm you are being followed.',
      'Call someone and describe where you are and what the person looks like, out loud.',
      'Use Fake call if you need a reason to stop, turn back or enter a shop.',
      'If you feel in danger, start SOS. Your circle gets your location by SMS.',
      'Call 112 for police help. Note the time, place and description later for a complaint.',
    ],
  ),
  SafetyGuide(
    id: 'online',
    title: 'Online harassment and stalking',
    summary: 'Save the evidence, block, and report.',
    keywords: ['cyber', 'online', 'social media', 'morphed', 'blackmail', 'troll'],
    tips: [
      'Do not delete messages. Take screenshots that show the username, date and time, and save links.',
      'Block and report the account on the platform. Most platforms have a reporting option for harassment and impersonation.',
      'Make your accounts private, review who can see your posts and turn off location sharing in photos.',
      'Change passwords and turn on two-step verification if you think an account was accessed.',
      'Do not pay or send anything to someone threatening to share images. Tell someone you trust.',
      'You can report cyber crime online at the National Cyber Crime Reporting Portal, cybercrime.gov.in, or at a police station.',
    ],
  ),
  SafetyGuide(
    id: 'rights',
    title: 'Your rights when reporting',
    summary: 'Police must register your complaint. You can ask for support.',
    keywords: ['fir', 'police', 'zero fir', 'complaint', 'law', 'rights'],
    tips: [
      'Zero FIR: you can file an FIR at any police station, whatever the place of the incident. The station must register it and transfer it to the right one.',
      'You can ask for your statement to be recorded by a woman officer.',
      'You are entitled to a free copy of the FIR. Check that it records what you said before you sign.',
      'You can bring a trusted person with you when you go to the police station.',
      'If the police refuse to register your complaint, you can write to a senior police officer.',
      'Shakti can help you draft an FIR description from the Guard tab. A draft is not a filed complaint.',
    ],
  ),
  SafetyGuide(
    id: 'shakti',
    title: 'Using Shakti in an emergency',
    summary: 'What happens when you press SOS, and what it cannot do.',
    keywords: ['sos', 'emergency', 'shake', 'power', 'siren', 'help'],
    tips: [
      'Tap SOS, press power three times or shake the phone, if you turned those on. A short countdown lets you cancel by mistake.',
      'Shakti hands an SMS with your location to the carrier for every active contact. Handoff is not delivery confirmation.',
      'Keep at least one trusted contact active and test SMS once so you know it works on your plan.',
      'Siren and flash draw attention. In stealth mode SOS runs silently.',
      'Medical ID can show your blood group, allergies and contacts from the lock screen if you allow it.',
      'Helplines: 112 emergency, 181 women helpline, 1091 women police, 1098 child helpline.',
    ],
  ),
];
