import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:syncfusion_flutter_charts/charts.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  final List<String> _reportTypes = [
    'Rendez-vous',
    'Patients',
    'Médecins',
    'Utilisateurs'
  ];
  String _selectedReportType = 'Rendez-vous';
  bool _isLoading = true;
  Map<String, dynamic> _stats = {};
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final futures = await Future.wait([
        FirebaseFirestore.instance.collection('appointments').get(),
        FirebaseFirestore.instance
            .collection('users')
            .where('role', isEqualTo: 'Patient')
            .get(),
        FirebaseFirestore.instance.collection('doctors').get(),
        FirebaseFirestore.instance.collection('users').get(),
      ]);

      final appointments = futures[0] as QuerySnapshot;
      final patients = futures[1] as QuerySnapshot;
      final doctors = futures[2] as QuerySnapshot;
      final users = futures[3] as QuerySnapshot;

      final now = DateTime.now();
      final thisMonth = DateTime(now.year, now.month);

      setState(() {
        _stats = {
          'totalAppointments': appointments.docs.length,
          'monthlyAppointments': appointments.docs.where((doc) {
            final data = doc.data() as Map<String, dynamic>;
            return data.containsKey('date') &&
                (data['date'] as Timestamp).toDate().isAfter(thisMonth);
          }).length,
          'appointmentStatus': _calculateStatusCount(appointments.docs),
          'patientCount': patients.docs.length,
          'doctorCount': doctors.docs.length,
          'userCount': users.docs.length,
          'specialtyDistribution':
              _calculateSpecialtyDistribution(doctors.docs),
          'appointmentTrend': _calculateMonthlyTrend(appointments.docs),
        };
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
        _errorMessage = "Erreur de chargement: ${e.toString()}";
      });
      _showErrorSnackbar(_errorMessage!);
    }
  }

  Map<String, int> _calculateStatusCount(
      List<QueryDocumentSnapshot> appointments) {
    final counts = {'Confirmé': 0, 'Annulé': 0, 'En attente': 0};
    for (final doc in appointments) {
      final data = doc.data() as Map<String, dynamic>;
      final status =
          data.containsKey('status') ? data['status'].toString() : 'En attente';
      counts[status] = (counts[status] ?? 0) + 1;
    }
    return counts;
  }

  Map<String, int> _calculateSpecialtyDistribution(
      List<QueryDocumentSnapshot> doctors) {
    final Map<String, int> distribution = {};
    for (final doc in doctors) {
      final data = doc.data() as Map<String, dynamic>;
      final specialty = data.containsKey('specialty')
          ? data['specialty'].toString()
          : 'Non spécifiée';
      distribution[specialty] = (distribution[specialty] ?? 0) + 1;
    }
    return distribution;
  }

  List<Map<String, dynamic>> _calculateMonthlyTrend(
      List<QueryDocumentSnapshot> appointments) {
    final now = DateTime.now();
    final months =
        List.generate(6, (i) => DateTime(now.year, now.month - 5 + i));

    return months.map((month) {
      final count = appointments.where((doc) {
        final data = doc.data() as Map<String, dynamic>;
        return data.containsKey('date') &&
            (data['date'] as Timestamp).toDate().year == month.year &&
            (data['date'] as Timestamp).toDate().month == month.month;
      }).length;

      return {
        'month': '${month.month}/${month.year}',
        'count': count,
      };
    }).toList();
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blue[50],
      body: Column(
        children: [
          Container(
            height: 180,
            decoration: const BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.only(
                bottomLeft: Radius.circular(60),
              ),
            ),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blue.withOpacity(0.3),
                          blurRadius: 10,
                          spreadRadius: 3,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.analytics,
                        size: 30, color: Colors.white),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    "Rapports & Statistiques",
                    style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.blue,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(15),
                boxShadow: [
                  BoxShadow(
                    color: Colors.blue.withOpacity(0.1),
                    blurRadius: 8,
                    spreadRadius: 2,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: DropdownButton<String>(
                value: _selectedReportType,
                isExpanded: true,
                underline: const SizedBox(),
                items: _reportTypes.map((type) {
                  return DropdownMenuItem(
                    value: type,
                    child: Text(type, style: GoogleFonts.poppins()),
                  );
                }).toList(),
                onChanged: (value) {
                  setState(() => _selectedReportType = value!);
                },
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.error_outline,
                                  size: 50, color: Colors.red),
                              const SizedBox(height: 20),
                              Text(
                                _errorMessage!,
                                textAlign: TextAlign.center,
                                style: GoogleFonts.poppins(fontSize: 16),
                              ),
                              const SizedBox(height: 20),
                              ElevatedButton(
                                onPressed: _loadStats,
                                child: const Text('Réessayer'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : _buildReportContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildReportContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 10),
      child: Column(
        children: [
          if (_selectedReportType == 'Rendez-vous') ...[
            _buildStatCard(
              title: 'Rendez-vous totaux',
              value: _stats['totalAppointments'].toString(),
              icon: Icons.calendar_today,
              color: Colors.blue,
            ),
            _buildStatCard(
              title: 'Ce mois-ci',
              value: _stats['monthlyAppointments'].toString(),
              icon: Icons.event_available,
              color: Colors.green,
            ),
            const SizedBox(height: 20),
            _buildStatusChart(),
            const SizedBox(height: 20),
            _buildTrendChart(),
          ],
          if (_selectedReportType == 'Patients') ...[
            _buildStatCard(
              title: 'Patients enregistrés',
              value: _stats['patientCount'].toString(),
              icon: Icons.people,
              color: Colors.purple,
            ),
          ],
          if (_selectedReportType == 'Médecins') ...[
            _buildStatCard(
              title: 'Médecins enregistrés',
              value: _stats['doctorCount'].toString(),
              icon: Icons.medical_services,
              color: Colors.orange,
            ),
            const SizedBox(height: 20),
            _buildSpecialtyChart(),
          ],
          if (_selectedReportType == 'Utilisateurs') ...[
            _buildStatCard(
              title: 'Utilisateurs totaux',
              value: _stats['userCount'].toString(),
              icon: Icons.supervised_user_circle,
              color: Colors.teal,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 15),
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withOpacity(0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 24, color: color),
            ),
            const SizedBox(width: 15),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: GoogleFonts.poppins(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
                Text(
                  value,
                  style: GoogleFonts.poppins(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusChart() {
    final statusData = _stats['appointmentStatus'] as Map<String, int>;
    final chartData =
        statusData.entries.map((e) => _ChartData(e.key, e.value)).toList();

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Statut des rendez-vous',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 250,
              child: SfCircularChart(
                series: <PieSeries<_ChartData, String>>[
                  PieSeries<_ChartData, String>(
                    dataSource: chartData,
                    xValueMapper: (_ChartData data, _) => data.x,
                    yValueMapper: (_ChartData data, _) => data.y,
                    dataLabelSettings: const DataLabelSettings(isVisible: true),
                    pointColorMapper: (_ChartData data, _) {
                      switch (data.x) {
                        case 'Confirmé':
                          return Colors.green;
                        case 'Annulé':
                          return Colors.red;
                        case 'En attente':
                          return Colors.orange;
                        default:
                          return Colors.blue;
                      }
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTrendChart() {
    final trendData = _stats['appointmentTrend'] as List<Map<String, dynamic>>;
    final chartData =
        trendData.map((e) => _ChartData(e['month'], e['count'])).toList();

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tendance mensuelle',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 250,
              child: SfCartesianChart(
                primaryXAxis: CategoryAxis(),
                primaryYAxis: NumericAxis(minimum: 0),
                series: <LineSeries<_ChartData, String>>[
                  LineSeries<_ChartData, String>(
                    dataSource: chartData,
                    xValueMapper: (_ChartData data, _) => data.x,
                    yValueMapper: (_ChartData data, _) => data.y,
                    markerSettings: const MarkerSettings(isVisible: true),
                    color: Colors.blue,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpecialtyChart() {
    final specialtyData = _stats['specialtyDistribution'] as Map<String, int>;
    final chartData = specialtyData.entries
        .map((e) => _ChartData(e.key, e.value))
        .toList()
      ..sort((a, b) => b.y.compareTo(a.y));

    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Répartition par spécialité',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              height: 300,
              child: SfCartesianChart(
                primaryXAxis: CategoryAxis(),
                primaryYAxis: NumericAxis(minimum: 0),
                series: <BarSeries<_ChartData, String>>[
                  BarSeries<_ChartData, String>(
                    dataSource: chartData,
                    xValueMapper: (_ChartData data, _) => data.x,
                    yValueMapper: (_ChartData data, _) => data.y,
                    dataLabelSettings: const DataLabelSettings(isVisible: true),
                    color: Colors.blue,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChartData {
  final String x;
  final int y;

  _ChartData(this.x, this.y);
}
