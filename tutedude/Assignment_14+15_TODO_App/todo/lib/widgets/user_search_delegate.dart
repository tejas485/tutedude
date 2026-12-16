import 'package:flutter/material.dart';
import '../utils/app_error_messages.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/database_service.dart';

class UserSearchDelegate extends StatefulWidget {
  const UserSearchDelegate({super.key});

  @override
  State<UserSearchDelegate> createState() => _UserSearchDelegateState();
}

class _UserSearchDelegateState extends State<UserSearchDelegate> {
  final DatabaseService _dbService = DatabaseService();
  final _searchController = TextEditingController();
  Map<String, dynamic>? _foundUserData;
  bool _isSearching = false;
  String? _targetUid;

  void _executeUserLookup() async {
    final inputId = _searchController.text.trim();
    if (inputId.isEmpty) return;

    setState(() {
      _isSearching = true;
      _foundUserData = null;
      _targetUid = null;
    });

    try {
      final normalized = inputId.startsWith('@')
          ? inputId.toLowerCase()
          : '@${inputId.toLowerCase()}';
      final results = await FirebaseFirestore.instance
          .collection('public_profiles')
          .where('username', isEqualTo: normalized)
          .limit(1)
          .get();
      if (results.docs.isNotEmpty && mounted) {
        final profile = results.docs.first;
        setState(() {
          _foundUserData = profile.data();
          _targetUid = profile.id;
        });
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No teammate found with that username.'),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              AppErrorMessages.from(
                e,
                fallback:
                    'We could not search for that user. Check your connection and try again.',
              ),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSearching = false);
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.black12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Find teammates by username',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 14,
              color: Colors.blueGrey,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _searchController,
                  decoration: const InputDecoration(
                    hintText: 'Search username (e.g. @alex_123)...',
                    prefixIcon: Icon(Icons.badge),
                    isDense: true,
                    border: OutlineInputBorder(),
                  ),
                  onSubmitted: (_) => _executeUserLookup(),
                ),
              ),
              const SizedBox(width: 8),
              IconButton.filled(
                icon: _isSearching
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.search),
                onPressed: _executeUserLookup,
              ),
            ],
          ),
          if (_foundUserData != null && _targetUid != null) ...[
            const SizedBox(height: 16),
            Card(
              color: Colors.blue.withValues(alpha: 0.05),
              child: ListTile(
                leading: const CircleAvatar(
                  child: Icon(Icons.verified_user, color: Colors.blue),
                ),
                title: const Text(
                  'Teammate Identity Matched',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                ),
                subtitle: Text(
                  '@${_foundUserData?['username'] ?? ''} · ${_foundUserData?['displayName'] ?? 'User'}',
                  style: const TextStyle(fontSize: 11),
                ),
                trailing: IconButton(
                  icon: const Icon(
                    Icons.chat_bubble_outline,
                    color: Colors.blue,
                  ),
                  tooltip: 'Initialize Secure P2P Direct Chat Thread',
                  onPressed: () async {
                    try {
                      await _dbService.sendDirectChatMessage(
                        _targetUid!,
                        'Hello! I found your profile through username search.',
                        'Teammate',
                      );
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Message sent. Open Messages to continue.',
                            ),
                          ),
                        );
                      }
                    } catch (error) {
                      if (context.mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              AppErrorMessages.from(
                                error,
                                fallback:
                                    'We could not start this conversation. Please try again.',
                              ),
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
