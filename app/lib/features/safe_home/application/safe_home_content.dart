/// Offline Safe Home text: safety-plan checklist, rights guidance and the
/// SMS visibility explainer. Plain const data so it works without a network.
///
/// Legal text is general information in plain language, not legal advice.
/// It names no section numbers and no phone numbers other than 112, 181,
/// 1091 and 1098. It should be reviewed by a lawyer or NGO before release.
library;

/// How to reach Safe Home while its Settings entry is hidden. Shown only
/// inside Safe Home, which is behind the PIN.
const safeHomeSecretEntry =
    'Safe Home is hidden from Settings unless you turn on "Show Safe Home". '
    'While it is hidden, press and hold the round Shakti badge at the top of '
    'Settings to open it. You will always be asked for your PIN.';

const safeHomeDuressNote = 'Your duress PIN never opens Safe Home. It opens the plain notes screen instead.';

const smsVisibilityTitle = 'Texts sent by Shakti stay in your Messages app';

const smsVisibilityText =
    'Messages sent by Shakti also appear in your phone\'s Messages app sent list. '
    'Shakti cannot delete them. This includes SOS alerts, check-ins and ride notices. '
    'Anyone who can open your Messages app may see them.';

const smsNeutralText =
    'You can make check-in, arrival and ride texts read like ordinary chat, for example a '
    'code word agreed with a trusted contact. SOS alerts always use the full '
    'emergency wording, so that help is clear.';

class PlanItem {
  const PlanItem({required this.id, required this.title, required this.detail, this.noteHint});

  final String id;
  final String title;
  final String detail;

  /// When set, the item has a private free-text answer.
  final String? noteHint;
}

class PlanSection {
  const PlanSection(this.title, this.items);
  final String title;
  final List<PlanItem> items;
}

const safetyPlanSections = <PlanSection>[
  PlanSection('Documents to keep ready', [
    PlanItem(
      id: 'docs_id',
      title: 'ID and address proof',
      detail: 'Aadhaar, voter ID, ration card or passport. Keep copies or photos somewhere safe outside the home.',
    ),
    PlanItem(
      id: 'docs_money',
      title: 'Bank and money',
      detail: 'Passbook, ATM card, some cash. A small amount kept with someone you trust can help.',
    ),
    PlanItem(
      id: 'docs_certificates',
      title: 'Certificates and records',
      detail: 'Marriage, birth and school certificates, property papers, medical records and any earlier complaints.',
    ),
    PlanItem(
      id: 'docs_go_bag',
      title: 'A go-bag',
      detail: 'Medicines, phone charger, spare keys, clothes and copies of documents, ready to take quickly.',
    ),
  ]),
  PlanSection('People and places', [
    PlanItem(
      id: 'safe_contacts',
      title: 'Safe contacts',
      detail: 'People you can call or go to at any hour.',
      noteHint: 'Names only, for example a neighbour or a friend',
    ),
    PlanItem(
      id: 'safe_place',
      title: 'A safe place to go',
      detail: 'A relative, friend or shelter you can reach quickly, and how you would get there.',
      noteHint: 'Where you would go',
    ),
    PlanItem(
      id: 'code_word',
      title: 'A code word',
      detail: 'Agree a word with a trusted contact that means "I need help, call for help". It can be sent as an ordinary text.',
      noteHint: 'Your code word',
    ),
    PlanItem(
      id: 'children_plan',
      title: 'Children',
      detail: 'If you have children, teach them how to call for help and where to go. Childline is 1098.',
    ),
  ]),
  PlanSection('Important numbers', [
    PlanItem(id: 'num_112', title: '112: Emergency', detail: 'Police, fire and ambulance in an emergency.'),
    PlanItem(
      id: 'num_181',
      title: '181: Women Helpline',
      detail: 'Support, information and referrals for women facing violence.',
    ),
    PlanItem(id: 'num_1091', title: '1091: Women police helpline', detail: 'Police help for women in some states.'),
  ]),
];

class RightsTopic {
  const RightsTopic({required this.title, required this.points});
  final String title;
  final List<String> points;
}

const rightsDisclaimer =
    'General information, not legal advice. Laws and procedures change and differ '
    'between states. A lawyer, a Protection Officer or the 181 Women Helpline can '
    'tell you what applies to you.';

const rightsTopics = <RightsTopic>[
  RightsTopic(
    title: 'Domestic violence is not only hitting',
    points: [
      'The Protection of Women from Domestic Violence Act, 2005 covers physical, sexual, verbal, emotional and economic abuse.',
      'Economic abuse includes taking your money, stopping you from working, or denying you basic needs.',
      'It protects women in a domestic relationship: wives, women in a live-in relationship, and mothers, sisters, daughters or widows living in the same household.',
    ],
  ),
  RightsTopic(
    title: 'Protection Officers',
    points: [
      'Each district has Protection Officers appointed by the state government.',
      'A Protection Officer can help you record what happened in a Domestic Incident Report, apply to a Magistrate, and reach shelter, medical help or legal aid.',
      'You can also apply to a Magistrate directly, or with help from a registered service provider or a lawyer.',
      'Free legal aid is available through Legal Services Authorities.',
    ],
  ),
  RightsTopic(
    title: 'What a Magistrate can order',
    points: [
      'A protection order, which stops the abuser from committing violence, contacting you or coming to your workplace.',
      'A residence order. You have a right to live in the shared household, and you cannot be thrown out of it except by a lawful process.',
      'Money for expenses and losses, temporary custody of children, and compensation.',
      'Breaking a protection order is itself an offence.',
    ],
  ),
  RightsTopic(
    title: 'Help on the phone',
    points: [
      'The 181 Women Helpline can give information and connect you to the police, a Protection Officer, shelter or a One Stop Centre (Sakhi Centre), which offers medical, legal and counselling support in one place.',
      'In immediate danger, call 112.',
      '1091 is a women police helpline in some states. 1098 is Childline, for children.',
    ],
  ),
  RightsTopic(
    title: 'Zero FIR',
    points: [
      'You can report a serious (cognizable) offence at any police station, even if it happened somewhere else.',
      'The police should register it, often called a Zero FIR, and transfer it to the right police station.',
      'You are entitled to a free copy of the FIR.',
      'If the police refuse to register it, you can write to a senior police officer or approach a Magistrate.',
    ],
  ),
  RightsTopic(
    title: 'About your journal',
    points: [
      'Your Safe Home journal is a personal record. It is not a police complaint and is not sent to anyone.',
      'Dated notes, photos of injuries and medical records can help a Protection Officer or lawyer understand what happened. Whether a record is accepted as evidence is decided by the court.',
    ],
  ),
];
