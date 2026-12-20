
import 'package:material_ui/material_ui.dart';
import '../services/account_restore_service.dart';
import 'create_profile_screen.dart';
import 'salah_dashboard_screen.dart';

class AccountRestoreScreen extends StatefulWidget {
  final CloudAccountOverview overview;

  const AccountRestoreScreen({
    super.key,
    required this.overview,
  });

  @override
  State<AccountRestoreScreen> createState() =>
      _AccountRestoreScreenState();
}

class _AccountRestoreScreenState
    extends State<AccountRestoreScreen> {
  late CloudAccountOverview _overview;
  bool _loading = false;

  static const forest = Color(0xFF123C32);
  static const emerald = Color(0xFF16845B);
  static const gold = Color(0xFFD9AD59);
  static const cream = Color(0xFFFFF8E9);

  @override
  void initState() {
    super.initState();
    _overview = widget.overview;
  }

  Future<void> _addProfile() async {
    final created = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const CreateProfileScreen(),
      ),
    );

    if (created != true || !mounted) return;

    setState(() => _loading = true);

    try {
      final updated =
          await AccountRestoreService().loadAccountOverview();

      if (!mounted) return;

      setState(() {
        _overview = updated;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() => _loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Refresh failed: $error')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        backgroundColor: forest,
        foregroundColor: Colors.white,
        title: const Text('Family Profiles'),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Icon(
                          Icons.cloud_done,
                          color: emerald,
                          size: 62,
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Your Account',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                            color: forest,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _overview.email,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.black54,
                          ),
                        ),
                        const SizedBox(height: 26),
                        Text(
                          _overview.hasExistingProfiles
                              ? 'Your Family (${_overview.profiles.length})'
                              : 'Start Your Family Journey',
                          style: const TextStyle(
                            color: forest,
                            fontWeight: FontWeight.bold,
                            fontSize: 19,
                          ),
                        ),
                        const SizedBox(height: 15),

                        if (_overview.profiles.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: gold),
                            ),
                            child: const Column(
                              children: [
                                Icon(
                                  Icons.family_restroom,
                                  size: 48,
                                  color: emerald,
                                ),
                                SizedBox(height: 12),
                                Text(
                                  'No family profiles found. '
                                  'Create your first profile to continue.',
                                  textAlign: TextAlign.center,
                                ),
                              ],
                            ),
                          ),

                        ..._overview.profiles.map((profile) {
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: gold.withValues(alpha: 0.4),
                              ),
                            ),
                            child: Row(
                              children: [
                                const CircleAvatar(
                                  backgroundColor: forest,
                                  child: Icon(
                                    Icons.person,
                                    color: gold,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        profile.name,
                                        style: const TextStyle(
                                          color: forest,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 16,
                                        ),
                                      ),
                                      Text('Age: ${profile.age}'),
                                      Text(
                                        'ID: ${profile.companionCode}',
                                        style: const TextStyle(
                                          color: emerald,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                
                                 IconButton(
  tooltip: 'Open Salah Dashboard',
  icon: const Icon(
    Icons.arrow_forward_ios,
    size: 18,
    color: emerald,
  ),
  onPressed: () {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SalahDashboardScreen(
          profileCode: profile.companionCode,
          profileName: profile.name,
        ),
      ),
    );
  },
),
                              ],
                            ),
                          );
                        }),

                        const SizedBox(height: 20),

                        SizedBox(
                          height: 54,
                          child: ElevatedButton.icon(
                            onPressed: _addProfile,
                            icon: const Icon(Icons.person_add),
                            label: Text(
                              _overview.profiles.isEmpty
                                  ? 'Create First Profile'
                                  : 'Add Family Member',
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: emerald,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
