import 'package:flutter/material.dart';
import '../../theme/app_typography.dart';
import 'home_storage_controller.dart';

class HomeStorageStatus extends StatelessWidget {
  const HomeStorageStatus({super.key, required this.storage});
  final HomeStorageController storage;
  @override
  Widget build(BuildContext context) {
    if (storage.ready) return const SizedBox.shrink();
    final message = storage.slowRemoval
        ? 'Storage is taking longer than expected. Wait for confirmation or close and reopen the app before starting another match.'
        : storage.discarding
            ? 'Removing the saved match…'
            : storage.loading
                ? 'Checking local data…'
                : storage.matchProblem == HomeMatchStorageProblem.removal
                    ? 'Could not confirm removal. Reload local data before continuing.'
                    : storage.matchProblem != null
                        ? 'Could not check your saved match. Retry before starting or resuming a game.'
                        : 'Could not load player names. Retry before starting a match.';
    return Container(
      key: const Key('home_storage_status'),
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF12121A),
        border: Border.all(color: AppTypography.gold),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: AppTypography.body,
            ),
          ),
          if (storage.failed && !storage.loading && !storage.discarding)
            TextButton.icon(
              key: const Key('retry_home_storage'),
              onPressed: storage.reload,
              icon: const Icon(Icons.refresh),
              label: const Text('Retry loading'),
            ),
        ],
      ),
    );
  }
}
