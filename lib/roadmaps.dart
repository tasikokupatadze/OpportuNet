import 'package:material_ui/material_ui.dart';

import 'app_ui.dart';

class RoadmapScreen extends StatefulWidget {
  const RoadmapScreen({super.key});

  @override
  State<RoadmapScreen> createState() => _RoadmapScreenState();
}

class _RoadmapScreenState extends State<RoadmapScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 4, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  final List<Map<String, dynamic>> roadmaps = [
    {
      'grade': '9th Grade',
      'subtitle': 'Explore your interests and build a strong foundation.',
      'private': [
        'Take challenging classes (IB, AP)',
        'Get involved in your community',
        'Take the PSAT 8/9 test',
      ],
      'public': [
        'Engage in school activities',
        'Try to get 50 volunteering hours',
        'Start preparing for SAT',
        'Think of a spike project and major',
      ],
      'summer': [
        'Attend prep classes',
        'Volunteer or join camps',
        'Start researching colleges',
        'Learn a new skill',
        'Think of research or nonprofit ideas',
      ],
    },
    {
      'grade': '10th Grade',
      'subtitle':
          'Develop your academic profile and pursue meaningful activities.',
      'private': [
        'Take challenging classes',
        'Start applying for club/school president role',
        'Continue preparing for PSAT, ACT, SAT tests',
        'Focus on maintaining a 3.5-4.0 GPA',
      ],
      'public': [
        'Start to form clubs that go well with your major',
        'Volunteering hours from 50 to 100',
        'Start to take part in national Olympiads and projects, such as MUN, Young Parliament, and programs your school initiates',
        'Start building your college resume',
        'Keep preparing for tests, take courses and receive certificates',
      ],
      'summer': [
        'Go on college visits',
        'Start thinking about your major and researching your dream/safety schools',
        'Start thinking about your research project',
        'Start building your own nonprofit, website, or project that fits your interests',
      ],
    },
    {
      'grade': '11th Grade',
      'subtitle': 'Strengthen your achievements and prepare for applications.',
      'private': [
        'Take challenging classes',
        'Take the PSAT test',
        'Take the ACT/SAT test',
        'Take the AP tests',
      ],
      'public': [
        'Identify who will write your letters of recommendation',
        'Start thinking about your essay structure and topics',
        'Take part in more Olympiads and try to join national teams in your desired subjects',
        'Start teaching kids for free',
        'Pursue leadership roles in your extracurriculars',
        'Pursue something special that will make you stand out in your application',
        'Start writing a research paper about your desired subject',
        'Consider working with a school counselor',
        'Ask your school counselor about letters of recommendation',
      ],
      'summer': [
        'Get a head start on your college applications',
        'Go on college visits',
        'Get a job, volunteer in summer camps, or find internships',
        'Publish your research project',
        'Finalize your college list',
      ],
    },
    {
      'grade': '12th Grade',
      'subtitle':
          'Complete your applications and make your university decision.',
      'private': ['Take challenging classes'],
      'public': [
        'Decide if you will apply Early Decision or Early Action',
        'Stay ahead of your application deadlines',
        'Tell your school where to send your transcripts',
        'Edit and perfect your application essays',
        'Apply for scholarships',
        'Finalize and submit your college applications',
        'Schedule and prepare for college interviews (if applicable)',
        'Finish strong and aim for your best grades',
        'Follow any additional instructions from colleges',
        'Review scholarship offers and financial aid awards',
        'Make your final college decision',
        'Complete the next steps to finalize your acceptance',
        'Accept financial aid awards and make decisions about housing',
      ],
      'summer': [
        'Celebrate your achievements',
        'Enjoy your last summer before university!',
      ],
    },
  ];

  // Georgian version of [roadmaps]; same structure, shown when the app is in Georgian.
  final List<Map<String, dynamic>> _roadmapsKa = [
    {
      'grade': 'მე-9 კლასი',
      'subtitle': 'აღმოაჩინეთ თქვენი ინტერესები და ჩაუყარეთ მყარი საფუძველი.',
      'private': [
        'აირჩიეთ რთული საგნები (IB, AP)',
        'ჩაერთეთ თქვენი თემის ცხოვრებაში',
        'ჩააბარეთ PSAT 8/9',
      ],
      'public': [
        'მიიღეთ მონაწილეობა სასკოლო აქტივობებში',
        'შეეცადეთ დააგროვოთ 50 საათი მოხალისეობა',
        'დაიწყეთ SAT-ისთვის მზადება',
        'იფიქრეთ თქვენს მთავარ პროექტსა და სპეციალობაზე',
      ],
      'summer': [
        'დაესწარით მოსამზადებელ კურსებს',
        'იმოხალისეთ ან წადით ბანაკებში',
        'დაიწყეთ კოლეჯების კვლევა',
        'ისწავლეთ ახალი უნარი',
        'მოიფიქრეთ კვლევითი ან არაკომერციული პროექტის იდეები',
      ],
    },
    {
      'grade': 'მე-10 კლასი',
      'subtitle':
          'განავითარეთ აკადემიური პროფილი და ჩაერთეთ მნიშვნელოვან აქტივობებში.',
      'private': [
        'აირჩიეთ რთული საგნები',
        'იყავით კანდიდატი კლუბის ან სკოლის პრეზიდენტის როლზე',
        'განაგრძეთ მზადება PSAT, ACT და SAT გამოცდებისთვის',
        'შეინარჩუნეთ 3.5-4.0 GPA',
      ],
      'public': [
        'დააარსეთ კლუბები, რომლებიც თქვენს სპეციალობას შეესაბამება',
        'გაზარდეთ მოხალისეობის საათები 50-დან 100-მდე',
        'მიიღეთ მონაწილეობა ეროვნულ ოლიმპიადებსა და პროექტებში, როგორიცაა MUN, ახალგაზრდული პარლამენტი და სკოლის ინიციატივები',
        'დაიწყეთ კოლეჯისთვის რეზიუმეს შედგენა',
        'განაგრძეთ გამოცდებისთვის მზადება, გაიარეთ კურსები და მიიღეთ სერტიფიკატები',
      ],
      'summer': [
        'ეწვიეთ კოლეჯებს',
        'იფიქრეთ სპეციალობაზე და მოიკვლიეთ ოცნების და სარეზერვო სასწავლებლები',
        'დაიწყეთ ფიქრი თქვენს კვლევით პროექტზე',
        'შექმენით საკუთარი არაკომერციული ორგანიზაცია, ვებსაიტი ან პროექტი თქვენი ინტერესების მიხედვით',
      ],
    },
    {
      'grade': 'მე-11 კლასი',
      'subtitle': 'გააძლიერეთ მიღწევები და მოემზადეთ განაცხადებისთვის.',
      'private': [
        'აირჩიეთ რთული საგნები',
        'ჩააბარეთ PSAT',
        'ჩააბარეთ ACT ან SAT',
        'ჩააბარეთ AP გამოცდები',
      ],
      'public': [
        'გადაწყვიტეთ, ვინ დაგიწერთ სარეკომენდაციო წერილებს',
        'დაიწყეთ ფიქრი ესეს სტრუქტურასა და თემებზე',
        'მიიღეთ მონაწილეობა მეტ ოლიმპიადაში და შეეცადეთ მოხვდეთ ეროვნულ ნაკრებში სასურველ საგნებში',
        'დაიწყეთ ბავშვების უფასოდ მომზადება',
        'აიღეთ ლიდერის როლი თქვენს აქტივობებში',
        'გააკეთეთ რაიმე განსაკუთრებული, რაც განაცხადში გამოგარჩევთ',
        'დაიწყეთ კვლევითი ნაშრომის წერა სასურველ საგანში',
        'განიხილეთ სასკოლო კონსულტანტთან მუშაობა',
        'სასკოლო კონსულტანტს ჰკითხეთ სარეკომენდაციო წერილების შესახებ',
      ],
      'summer': [
        'ადრევე დაიწყეთ კოლეჯის განაცხადებზე მუშაობა',
        'ეწვიეთ კოლეჯებს',
        'დაიწყეთ მუშაობა, იმოხალისეთ საზაფხულო ბანაკებში ან მოძებნეთ სტაჟირება',
        'გამოაქვეყნეთ თქვენი კვლევითი პროექტი',
        'დაასრულეთ კოლეჯების სია',
      ],
    },
    {
      'grade': 'მე-12 კლასი',
      'subtitle': 'დაასრულეთ განაცხადები და მიიღეთ საბოლოო გადაწყვეტილება.',
      'private': ['აირჩიეთ რთული საგნები'],
      'public': [
        'გადაწყვიტეთ, მიმართავთ თუ არა Early Decision-ით ან Early Action-ით',
        'წინასწარ გაითვალისწინეთ განაცხადების ვადები',
        'აცნობეთ სკოლას, სად გააგზავნოს ნიშნების ფურცელი (transcript)',
        'დაარედაქტირეთ და დახვეწეთ ესეები',
        'შეიტანეთ განაცხადი სტიპენდიებზე',
        'დაასრულეთ და გააგზავნეთ კოლეჯის განაცხადები',
        'დაგეგმეთ და მოემზადეთ გასაუბრებებისთვის (საჭიროების შემთხვევაში)',
        'წელი ძლიერად დაასრულეთ და მიიღეთ საუკეთესო ნიშნები',
        'შეასრულეთ კოლეჯების დამატებითი მითითებები',
        'განიხილეთ სტიპენდიებისა და ფინანსური დახმარების შეთავაზებები',
        'მიიღეთ საბოლოო გადაწყვეტილება კოლეჯის შესახებ',
        'გაიარეთ ჩარიცხვის დასასრულებელი ნაბიჯები',
        'დაეთანხმეთ ფინანსურ დახმარებას და გადაწყვიტეთ საცხოვრებლის საკითხი',
      ],
      'summer': [
        'იზეიმეთ თქვენი მიღწევები',
        'ისიამოვნეთ უნივერსიტეტამდე ბოლო ზაფხულით!',
      ],
    },
  ];

  Widget _buildCategory({
    required String title,
    required IconData icon,
    required List<String> items,
  }) {
    return Container(
      margin: EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
            color: context.isDark
                ? Theme.of(context).colorScheme.outlineVariant
                : const Color(0xffe7eef4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: brandBlue.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: context.accent, size: 21),
              ),
              SizedBox(width: 12),
              Expanded(
                  child: Text(
                title,
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              )),
            ],
          ),
          SizedBox(height: 17),
          ...items.asMap().entries.map((entry) {
            return Padding(
              padding: EdgeInsets.only(bottom: 13),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 23,
                    height: 23,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: brandBlue.withValues(alpha: 0.2),
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      '${entry.key + 1}',
                      style: TextStyle(
                        color: context.accent,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      entry.value,
                      style: TextStyle(
                        fontSize: 14,
                        height: 1.5,
                        color: Theme.of(context).colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildGradePage(Map<String, dynamic> roadmap) {
    return SingleChildScrollView(
      key: PageStorageKey(roadmap['grade']),
      padding: EdgeInsets.fromLTRB(16, 18, 16, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: context.bannerGradient,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  roadmap['grade'],
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                    color: context.onBanner,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  roadmap['subtitle'],
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: context.isDark
                        ? context.onBanner
                        : const Color(0xff244c63),
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: 22),
          _buildCategory(
            title: context.l10n.privateSchools,
            icon: Icons.school_outlined,
            items: List<String>.from(roadmap['private']),
          ),
          _buildCategory(
            title: context.l10n.publicSchools,
            icon: Icons.account_balance_outlined,
            items: List<String>.from(roadmap['public']),
          ),
          _buildCategory(
            title: context.l10n.summer,
            icon: Icons.wb_sunny_outlined,
            items: List<String>.from(roadmap['summer']),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        centerTitle: true,
        title: Image.asset('assets/opportunet1.png', height: 55),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(58),
          child: Container(
            color: Theme.of(context).colorScheme.surface,
            padding: EdgeInsets.fromLTRB(12, 0, 12, 10),
            child: Container(
              height: 46,
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
                borderRadius: BorderRadius.circular(14),
              ),
              child: TabBar(
                controller: _tabController,
                indicatorSize: TabBarIndicatorSize.tab,
                dividerColor: Colors.transparent,
                indicator: BoxDecoration(
                  color: brandBlue,
                  borderRadius: BorderRadius.circular(12),
                ),
                labelColor: brandInk,
                unselectedLabelColor: context.isDark
                    ? Theme.of(context).colorScheme.onSurfaceVariant
                    : Colors.grey.shade600,
                labelStyle: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
                tabs: [
                  Tab(text: context.l10n.grade9),
                  Tab(text: context.l10n.grade10),
                  Tab(text: context.l10n.grade11),
                  Tab(text: context.l10n.grade12),
                ],
              ),
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: (Localizations.localeOf(context).languageCode == 'ka'
                ? _roadmapsKa
                : roadmaps)
            .map(_buildGradePage)
            .toList(),
      ),
    );
  }
}
