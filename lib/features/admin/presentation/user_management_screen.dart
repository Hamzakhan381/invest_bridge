import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import '../../../shared/utils/constants.dart';
import '../../../shared/widgets/animated_list_item.dart';
import '../../../shared/widgets/confirmation_dialog.dart';
import '../../../shared/widgets/error_display.dart';
import '../../auth/domain/user_model.dart';
import '../providers/admin_providers.dart';

/// Admin screen for viewing, searching, blocking, and unblocking user accounts.
class UserManagementScreen extends ConsumerStatefulWidget {
  const UserManagementScreen({super.key});

  @override
  ConsumerState<UserManagementScreen> createState() =>
      _UserManagementScreenState();
}

class _UserManagementScreenState extends ConsumerState<UserManagementScreen> {
  final _searchController = TextEditingController();
  String _searchQuery = '';
  String? _processingUserId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _toggleBlock(User user) async {
    final isBlocked = user.accountStatus == 'blocked';
    if (!isBlocked) {
      final confirmed = await BlockUserConfirmationDialog.show(
        context: context,
        userName: user.fullName,
      );
      if (!confirmed) return;
    }

    setState(() => _processingUserId = user.uid);
    try {
      final repo = ref.read(adminRepositoryProvider);
      if (isBlocked) {
        await repo.unblockUser(user.uid);
      } else {
        await repo.blockUser(user.uid);
      }
      ref.invalidate(allUsersProvider);
      ref.invalidate(platformStatisticsProvider);
      ref.invalidate(adminDashboardStatsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isBlocked
                  ? '${user.fullName} has been unblocked.'
                  : '${user.fullName} has been blocked.',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update account status: $e'),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _processingUserId = null);
      }
    }
  }

  void _showUserDetails(User user) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(user.fullName),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('UID: ${user.uid}'),
            const SizedBox(height: 6),
            Text('Email: ${user.email}'),
            const SizedBox(height: 6),
            Text('Role: ${userRoleLabels[user.role] ?? user.role}'),
            const SizedBox(height: 6),
            Text('Status: ${user.accountStatus.toUpperCase()}'),
            const SizedBox(height: 6),
            Text(
              'Profile Complete: ${user.profileComplete ? 'Yes' : 'No'}',
            ),
            const SizedBox(height: 6),
            Text(
              'Joined: ${DateFormat.yMMMd().format(user.createdAt)}',
            ),
          ],
        ),
        actions: [
          if (user.role != 'admin')
            TextButton(
              onPressed: () {
                Navigator.of(ctx).pop();
                _toggleBlock(user);
              },
              child: Text(
                user.accountStatus == 'blocked' ? 'Unblock User' : 'Block User',
              ),
            ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchQuery.trim().isEmpty ? null : _searchQuery.trim();
    final usersAsync = ref.watch(allUsersProvider(query));
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('User Management'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              key: const Key('admin_user_search'),
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by name or email...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                border: const OutlineInputBorder(),
              ),
              onChanged: (value) => setState(() => _searchQuery = value),
            ),
          ),
          Expanded(
            child: usersAsync.when(
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (error, _) => ErrorDisplay(
                message: 'Failed to load users. Please try again.',
                onRetry: () => ref.invalidate(allUsersProvider(query)),
              ),
              data: (users) {
                if (users.isEmpty) {
                  return const Center(
                    child: Text('No users found.'),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: users.length,
                  itemBuilder: (context, index) {
                    final user = users[index];
                    final isBlocked = user.accountStatus == 'blocked';
                    final isProcessing = _processingUserId == user.uid;

                    return FadeSlideIn(
                      index: index,
                      child: Card(
                        margin: const EdgeInsets.only(bottom: 10),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isBlocked
                                ? colorScheme.errorContainer
                                : colorScheme.primaryContainer,
                            child: Icon(
                              isBlocked ? Icons.block : Icons.person_outline,
                              color: isBlocked
                                  ? colorScheme.onErrorContainer
                                  : colorScheme.onPrimaryContainer,
                            ),
                          ),
                          title: Text(
                            user.fullName,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(user.email),
                              const SizedBox(height: 4),
                              Wrap(
                                spacing: 6,
                                children: [
                                  Chip(
                                    label: Text(
                                      userRoleLabels[user.role] ?? user.role,
                                      style: const TextStyle(fontSize: 11),
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                  Chip(
                                    label: Text(
                                      user.accountStatus.toUpperCase(),
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: isBlocked
                                            ? colorScheme.error
                                            : Colors.green,
                                      ),
                                    ),
                                    visualDensity: VisualDensity.compact,
                                  ),
                                ],
                              ),
                            ],
                          ),
                          trailing: user.role == 'admin'
                              ? null
                              : OutlinedButton(
                                  key: Key('toggle_block_${user.uid}'),
                                  onPressed: isProcessing
                                      ? null
                                      : () => _toggleBlock(user),
                                  child: Text(isBlocked ? 'Unblock' : 'Block'),
                                ),
                          onTap: () => _showUserDetails(user),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
