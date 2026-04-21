import 'package:flutter/material.dart';
import 'package:hgr_consult/Departments_Management_Page.dart';
import 'package:hgr_consult/admin_register_doctor_page.dart';
import 'package:hgr_consult/assign.dart';
import 'package:hgr_consult/profile_page.dart';
import 'package:hgr_consult/providers/admin_dashboard_provider.dart';
import 'AppointmentsManagementPage.dart';
import 'DoctorsManagementPage.dart';
import 'ReportsPage.dart';
import 'PatientsManagementPage.dart';
import 'notifications_page.dart';
import 'AdminProfilePage.dart';
import 'SpecialtiesManagementPage.dart';
import 'package:provider/provider.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({Key? key, required this.adminId}) : super(key: key);
  final String adminId;

  @override
  _AdminDashboardState createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  bool _isRailExtended = true;
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  // Données simulées
  final List<Map<String, dynamic>> _weeklyAppointments = [
    {"day": "Lun", "count": 12},
    {"day": "Mar", "count": 18},
    {"day": "Mer", "count": 15},
    {"day": "Jeu", "count": 22},
    {"day": "Ven", "count": 17},
    {"day": "Sam", "count": 8},
    {"day": "Dim", "count": 5},
  ];

  final List<Map<String, dynamic>> _recentActivities = [
    {
      "icon": Icons.calendar_today,
      "title": "Nouveau RDV",
      "description": "Dr. Dupont - 10:30",
      "time": "15 min",
      "color": Colors.blue
    },
    {
      "icon": Icons.person_add,
      "title": "Nouveau patient",
      "description": "Jean Martin",
      "time": "1h",
      "color": Colors.green
    },
    {
      "icon": Icons.medical_services,
      "title": "Médecin ajouté",
      "description": "Dr. Sophie Leroy",
      "time": "2h",
      "color": Colors.purple
    },
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );
    _animationController.forward();
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _navigateToPage(Widget page) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, animation, __) => page,
        transitionsBuilder: (_, animation, __, child) {
          return FadeTransition(
            opacity: animation,
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  void _onDestinationSelected(int index) {
    final pages = [
      AllAppointmentsPage(),
      const DoctorsListPage(),
      const ReportsPage(),
      const PatientsManagementPage(),
      const NotificationsPage(),
      ProfilePage(),
      const SpecialtiesManagementPage(),
      const RegistrationScreen(),
      const AdminAppointmentAssignmentPage(),
    ];

    if (index >= 0 && index < pages.length) {
      _navigateToPage(pages[index]);
    }

    setState(() {
      _selectedIndex = index;
      _animationController.reset();
      _animationController.forward();
    });
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isLargeScreen = size.width > 1200;

    return ChangeNotifierProvider(
      create: (_) => AdminDashboardProvider(),
      child: Scaffold(
        key: _scaffoldKey,
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: _buildAppBar(),
        body: Row(
          children: [
            if (isLargeScreen) _buildDesktopNavigationRail(),
            Expanded(
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isLargeScreen ? 32 : 16,
                    vertical: 16,
                  ),
                  child: CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(child: _buildHeaderSection()),
                      SliverToBoxAdapter(child: _buildStatsCards(size)),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        sliver: _buildMainFeaturesGrid(isLargeScreen),
                      ),
                      SliverToBoxAdapter(child: _buildChartsSection()),
                      SliverToBoxAdapter(child: _buildRecentActivitySection()),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        drawer: !isLargeScreen ? _buildMobileDrawer() : null,
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      title: Text(
        _isRailExtended ? "Tableau de Bord Administratif" : "Admin",
        style: const TextStyle(
          fontWeight: FontWeight.w600,
          fontSize: 20,
          color: Colors.white,
        ),
      ),
      backgroundColor: const Color(0xFF2E3B4E),
      elevation: 0,
      centerTitle: true,
      actions: [
        IconButton(
          icon: const Badge(
            smallSize: 8,
            child: Icon(Icons.notifications_none, size: 26),
          ),
          onPressed: () => _onDestinationSelected(4),
        ),
        const SizedBox(width: 8),
        IconButton(
          icon: const Icon(Icons.person_outline, size: 26),
          onPressed: () => _onDestinationSelected(5),
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  Widget _buildDesktopNavigationRail() {
    return MouseRegion(
      onEnter: (_) => setState(() => _isRailExtended = true),
      onExit: (_) => setState(() => _isRailExtended = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: _isRailExtended ? 240 : 72,
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 16,
              offset: const Offset(4, 0),
            ),
          ],
        ),
        child: Column(
          children: [
            const SizedBox(height: 16),
            _buildUserProfileSection(),
            const SizedBox(height: 24),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: _buildNavItems(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUserProfileSection() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: AnimatedCrossFade(
        duration: const Duration(milliseconds: 200),
        crossFadeState: _isRailExtended
            ? CrossFadeState.showFirst
            : CrossFadeState.showSecond,
        firstChild: Row(
          children: [
            const CircleAvatar(
              radius: 20,
              backgroundColor: Color(0xFFE0F2FE),
              child: Icon(Icons.person, color: Color(0xFF2E3B4E)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Administrateur',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: Colors.grey[800],
                    ),
                  ),
                  Text(
                    'admin@hgr-consult.com',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        secondChild: const Center(
          child: CircleAvatar(
            radius: 20,
            backgroundColor: Color(0xFFE0F2FE),
            child: Icon(Icons.person, color: Color(0xFF2E3B4E)),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bienvenue, Administrateur',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.w600,
            color: Colors.grey[800],
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Voici un aperçu de votre système médical',
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey[600],
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildStatsCards(Size size) {
    final isSmall = size.width < 600;

    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        Consumer<AdminDashboardProvider>(
          builder: (context, provider, child) {
            return _buildStatCard(
              title: "Rendez-vous",
              value: provider.isLoading
                  ? "..."
                  : provider.appointmentCount.toString(),
              change: "+12%", // You might want to calculate this dynamically
              icon: Icons.calendar_today,
              color: const Color(0xFF4E7AFF),
              isSmall: isSmall,
            );
          },
        ),
        Consumer<AdminDashboardProvider>(
          builder: (context, provider, child) {
            return _buildStatCard(
              title: "Médecins",
              value:
                  provider.isLoading ? "..." : provider.doctorCount.toString(),
              change: "+2", // You might want to calculate this dynamically
              icon: Icons.wb_twighlight,
              color: const Color(0xFF00C4A3),
              isSmall: isSmall,
            );
          },
        ),
        Consumer<AdminDashboardProvider>(
          builder: (context, provider, child) {
            return _buildStatCard(
              title: "Patients",
              value:
                  provider.isLoading ? "..." : provider.patientCount.toString(),
              change: "+28", // You might want to calculate this dynamically
              icon: Icons.people_alt,
              color: const Color(0xFF9C27B0),
              isSmall: isSmall,
            );
          },
        ),
        if (!isSmall) _buildQuickActionCard(),
      ],
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required String change,
    required IconData icon,
    required Color color,
    required bool isSmall,
  }) {
    return Container(
      width: isSmall ? double.infinity : 180,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, size: 20, color: color),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  change,
                  style: TextStyle(
                    fontSize: 12,
                    color: color,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.grey,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionCard() {
    return Container(
      width: 180,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF2E3B4E),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "Actions rapides",
            style: TextStyle(
              fontSize: 14,
              color: Colors.white70,
            ),
          ),
          const SizedBox(height: 12),
          _buildQuickActionButton(
            icon: Icons.add,
            label: "Nouveau médecin",
            onTap: () => _navigateToPage(const RegistrationScreen()),
          ),
          _buildQuickActionButton(
            icon: Icons.calendar_today,
            label: "Nouveau RDV",
            onTap: () =>
                _navigateToPage(const AdminAppointmentAssignmentPage()),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Row(
          children: [
            Icon(icon, size: 18, color: Colors.white),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMainFeaturesGrid(bool isLargeScreen) {
    return SliverGrid(
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isLargeScreen ? 3 : 2,
        mainAxisSpacing: 16,
        crossAxisSpacing: 16,
        childAspectRatio: 1.4,
      ),
      delegate: SliverChildListDelegate([
        Consumer<AdminDashboardProvider>(
          builder: (context, provider, child) {
            return _buildFeatureCard(
              icon: Icons.calendar_month,
              title: "Gestion des rendez-vous",
              subtitle: "${provider.appointmentCount} rendez-vous aujourd'hui",
              color: const Color(0xFF4E7AFF),
              onTap: () => _navigateToPage(AllAppointmentsPage()),
            );
          },
        ),
        Consumer<AdminDashboardProvider>(
          builder: (context, provider, child) {
            return _buildFeatureCard(
              icon: Icons.medical_services,
              title: "Gestion des médecins",
              subtitle: "${provider.doctorCount} médecins enregistrés",
              color: const Color(0xFF00C4A3),
              onTap: () => _navigateToPage(const DoctorsListPage()),
            );
          },
        ),
        _buildFeatureCard(
          icon: Icons.bar_chart,
          title: "Rapports analytiques",
          subtitle: "Statistiques et analyses",
          color: const Color(0xFFFF7043),
          onTap: () => _navigateToPage(const ReportsPage()),
        ),
        Consumer<AdminDashboardProvider>(
          builder: (context, provider, child) {
            return _buildFeatureCard(
              icon: Icons.people,
              title: "Gestion des patients",
              subtitle: "${provider.patientCount} patients enregistrés",
              color: const Color(0xFF9C27B0),
              onTap: () => _navigateToPage(const PatientsManagementPage()),
            );
          },
        ),
        _buildFeatureCard(
          icon: Icons.medical_information,
          title: "Spécialités médicales",
          subtitle: "12 spécialités disponibles",
          color: const Color(0xFF4CAF50),
          onTap: () => _navigateToPage(const SpecialtiesManagementPage()),
        ),
        _buildFeatureCard(
          icon: Icons.business,
          title: "Gestion des départements",
          subtitle: "5 départements actifs",
          color: const Color(0xFF009688),
          onTap: () => _navigateToPage(const DepartmentsManagementPage()),
        ),
      ]),
    );
  }

  Widget _buildFeatureCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Card(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                color.withOpacity(0.05),
                color.withOpacity(0.02),
              ],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: Colors.grey.withOpacity(0.1),
              width: 1,
            ),
          ),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: color, size: 24),
              ),
              const Spacer(),
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Colors.grey[800],
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey[600],
                ),
              ),
              const Spacer(),
              Row(
                children: [
                  Text(
                    "Accéder",
                    style: TextStyle(
                      fontSize: 13,
                      color: color,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(Icons.arrow_forward, size: 16, color: color),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChartsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Statistiques hebdomadaires",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Color(0xFF2E3B4E),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: SizedBox(
            height: 300,
            child: CustomPaint(
              painter: _WeeklyStatsChartPainter(_weeklyAppointments),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRecentActivitySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        const Text(
          "Activité récente",
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: Color(0xFF2E3B4E),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            children: [
              for (var activity in _recentActivities)
                Column(
                  children: [
                    _buildActivityItem(
                      icon: activity["icon"] as IconData,
                      title: activity["title"] as String,
                      description: activity["description"] as String,
                      time: activity["time"] as String,
                      color: activity["color"] as Color,
                    ),
                    if (activity != _recentActivities.last)
                      const Divider(height: 24, thickness: 0.5),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildActivityItem({
    required IconData icon,
    required String title,
    required String description,
    required String time,
    required Color color,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, size: 20, color: color),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
              Text(
                description,
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
        ),
        Text(
          time,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[500],
          ),
        ),
      ],
    );
  }

  List<Widget> _buildNavItems() {
    return [
      _buildNavItem(0, Icons.calendar_today, "Rendez-vous"),
      _buildNavItem(1, Icons.medical_services, "Médecins"),
      _buildNavItem(2, Icons.bar_chart, "Rapports"),
      _buildNavItem(3, Icons.people, "Patients"),
      _buildNavItem(4, Icons.notifications, "Notifications"),
      _buildNavItem(5, Icons.person, "Profil"),
      _buildNavItem(6, Icons.medical_information, "Spécialités"),
      _buildNavItem(7, Icons.supervised_user_circle, "Utilisateurs"),
      _buildNavItem(8, Icons.assignment, "Assigner RDV"),
      const Spacer(),
      _buildNavItem(-1, Icons.logout, "Déconnexion", isLogout: true),
    ];
  }

  Widget _buildNavItem(int index, IconData icon, String label,
      {bool isLogout = false}) {
    final isSelected = _selectedIndex == index;
    final color = isSelected ? const Color(0xFF4E7AFF) : Colors.grey[600];

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isSelected
            ? const Color(0xFF4E7AFF).withOpacity(0.1)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(8),
      ),
      child: ListTile(
        leading: Icon(icon, color: isLogout ? Colors.red[400] : color),
        title: _isRailExtended
            ? Text(
                label,
                style: TextStyle(
                  color: isLogout ? Colors.red[400] : color,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.normal,
                  fontSize: 13,
                ),
              )
            : null,
        minLeadingWidth: 24,
        dense: true,
        horizontalTitleGap: 4,
        onTap: () =>
            isLogout ? Navigator.pop(context) : _onDestinationSelected(index),
      ),
    );
  }

  Widget _buildMobileDrawer() {
    return Drawer(
      width: 280,
      shape: const RoundedRectangleBorder(),
      child: Container(
        color: Colors.white,
        child: Column(
          children: [
            _buildDrawerHeader(),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: _buildNavItems(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawerHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
      color: const Color(0xFF2E3B4E),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const CircleAvatar(
            radius: 30,
            backgroundColor: Color(0xFFE0F2FE),
            child: Icon(Icons.person, size: 30, color: Color(0xFF2E3B4E)),
          ),
          const SizedBox(height: 16),
          const Text(
            'Administrateur',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w600,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'admin@hgr-consult.com',
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withOpacity(0.8),
            ),
          ),
        ],
      ),
    );
  }
}

class _WeeklyStatsChartPainter extends CustomPainter {
  final List<Map<String, dynamic>> data;

  _WeeklyStatsChartPainter(this.data);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.blue
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    final fillPaint = Paint()
      ..color = Colors.blue.withOpacity(0.1)
      ..style = PaintingStyle.fill;

    final path = Path();
    final fillPath = Path();

    final xStep = size.width / (data.length - 1);
    final maxValue =
        data.map((e) => e["count"] as int).reduce((a, b) => a > b ? a : b);
    final yScale = size.height / maxValue;

    for (var i = 0; i < data.length; i++) {
      final x = i * xStep;
      final y = size.height - (data[i]["count"] as int) * yScale;

      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    canvas.drawPath(fillPath, fillPaint);
    canvas.drawPath(path, paint);

    final pointPaint = Paint()
      ..color = Colors.blue
      ..style = PaintingStyle.fill;

    for (var i = 0; i < data.length; i++) {
      final x = i * xStep;
      final y = size.height - (data[i]["count"] as int) * yScale;
      canvas.drawCircle(Offset(x, y), 4, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}
