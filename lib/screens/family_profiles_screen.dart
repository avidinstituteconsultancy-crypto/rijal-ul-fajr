
import 'dart:convert';
import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

import '../services/family_profile_management_service.dart';
import 'create_profile_screen.dart';
import 'salah_dashboard_screen.dart';

class FamilyProfilesScreen extends StatefulWidget {
  const FamilyProfilesScreen({super.key});

  @override
  State<FamilyProfilesScreen> createState() =>
      _FamilyProfilesScreenState();
}

class _FamilyProfilesScreenState extends State<FamilyProfilesScreen> {
  final _service = FamilyProfileManagementService();

  static const forest = Color(0xFF123C32);
  static const emerald = Color(0xFF16845B);
  static const gold = Color(0xFFD9AD59);
  static const cream = Color(0xFFFFF8E9);

  bool _busy = false;

  void _message(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  Future<void> _openProfile(FamilyProfileRecord profile) async {
    setState(() => _busy = true);

    try {
      await _service.selectActiveProfile(profile.code);

      if (!mounted) return;

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => SalahDashboardScreen(
            profileCode: profile.code,
            profileName: profile.name,
          ),
        ),
      );
    } catch (error) {
      if (mounted) _message('Could not open profile: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addProfile() async {
    final result = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => const CreateProfileScreen(),
      ),
    );

    if (result == true && mounted) {
      _message('Family profile created successfully.');
    }
  }

  Future<void> _editProfile(FamilyProfileRecord profile) async {
    final nameController = TextEditingController(text: profile.name);
    final ageController =
        TextEditingController(text: profile.age.toString());

    Uint8List? photoBytes;

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('Edit Family Profile'),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (photoBytes != null)
                      CircleAvatar(
                        radius: 38,
                        backgroundImage: MemoryImage(photoBytes!),
                      )
                    else
                      const CircleAvatar(
                        radius: 38,
                        backgroundColor: forest,
                        child: Icon(Icons.person, color: gold, size: 35),
                      ),

                    const SizedBox(height: 12),

                    OutlinedButton.icon(
                      onPressed: () async {
                        try {
                          final picked = await ImagePicker().pickImage(
                            source: ImageSource.gallery,
                            imageQuality: 65,
                            maxWidth: 720,
                            maxHeight: 720,
                          );

                          if (picked == null) return;

                          final bytes = await picked.readAsBytes();

                          if (bytes.length > 450 * 1024) {
                            if (context.mounted) {
                              _message(
                                'Choose a smaller photo (maximum 450 KB).',
                              );
                            }
                            return;
                          }

                          setDialogState(() => photoBytes = bytes);
                        } catch (error) {
                          if (context.mounted) {
                            _message('Could not select photo: $error');
                          }
                        }
                      },
                      icon: const Icon(Icons.photo_library),
                      label: const Text('Choose Photo'),
                    ),

                    const SizedBox(height: 16),

                    TextField(
                      controller: nameController,
                      maxLength: 60,
                      decoration: const InputDecoration(
                        labelText: 'Full Name',
                      ),
                    ),

                    TextField(
                      controller: ageController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Age',
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext, false),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () => Navigator.pop(dialogContext, true),
                  child: const Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == true && mounted) {
      try {
        await _service.updateProfile(
          code: profile.code,
          name: nameController.text,
          age: int.parse(ageController.text),
          imageBytes: photoBytes,
        );

        _message('Family profile updated.');
      } catch (error) {
        _message('Update failed: $error');
      }
    }

    nameController.dispose();
    ageController.dispose();
  }

  Future<void> _deleteProfile(FamilyProfileRecord profile) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete Family Profile?'),
        content: Text(
          'Permanently delete ${profile.name} and its saved prayer, '
          'alarm, Ramadan and companion records from your cloud account? '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await _service.deleteProfile(profile.code);
      if (mounted) _message('Profile deleted.');
    } catch (error) {
      if (mounted) _message('Deletion failed: $error');
    }
  }

  Widget _avatar(FamilyProfileRecord profile) {
    final encoded = profile.imageBase64;

    if (encoded != null && encoded.isNotEmpty) {
      try {
        return CircleAvatar(
          radius: 27,
          backgroundImage: MemoryImage(base64Decode(encoded)),
        );
      } catch (_) {
        // Fall back to the initials avatar.
      }
    }

    return CircleAvatar(
      radius: 27,
      backgroundColor: forest,
      child: Text(
        profile.name.isEmpty ? '?' : profile.name[0].toUpperCase(),
        style: const TextStyle(
          color: gold,
          fontSize: 21,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: cream,
      appBar: AppBar(
        backgroundColor: forest,
        foregroundColor: Colors.white,
        title: const Text('Your Family'),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _busy ? null : _addProfile,
        backgroundColor: emerald,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.person_add),
        label: const Text('Add Member'),
      ),
      body: StreamBuilder(
        stream: _service.watchAccount(),
        builder: (context, accountSnapshot) {
          final activeCode =
              accountSnapshot.data?.data()?['activeProfileCode'];

          return StreamBuilder<List<FamilyProfileRecord>>(
            stream: _service.watchProfiles(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                  child: CircularProgressIndicator(color: emerald),
                );
              }

              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text('Could not load family profiles:\n${snapshot.error}'),
                  ),
                );
              }

              final profiles = snapshot.data ?? [];

              if (profiles.isEmpty) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(26),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.family_restroom,
                          size: 70,
                          color: emerald,
                        ),
                        const SizedBox(height: 18),
                        const Text(
                          'Start Your Family Journey',
                          style: TextStyle(
                            color: forest,
                            fontSize: 23,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        const Text(
                          'Create your first profile to begin tracking Salah.',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 20),
                        ElevatedButton(
                          onPressed: _addProfile,
                          child: const Text('Create First Profile'),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return ListView(
                padding: const EdgeInsets.fromLTRB(18, 20, 18, 100),
                children: [
                  const Text(
                    'Choose a profile to open its Salah dashboard. '
                    'Use the menu to edit or delete a member.',
                    style: TextStyle(color: Colors.black54, height: 1.5),
                  ),
                  const SizedBox(height: 18),

                  ...profiles.map((profile) {
                    final active = activeCode == profile.code;

                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      color: Colors.white,
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        leading: _avatar(profile),
                        title: Text(
                          profile.name,
                          style: const TextStyle(
                            color: forest,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Text(
                          'Age ${profile.age} • ID ${profile.code}'
                          '${active ? ' • Active' : ''}',
                        ),
                        onTap: _busy ? null : () => _openProfile(profile),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'edit') {
                              _editProfile(profile);
                            } else if (value == 'delete') {
                              _deleteProfile(profile);
                            }
                          },
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'edit',
                              child: Text('Edit profile'),
                            ),
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete profile'),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
