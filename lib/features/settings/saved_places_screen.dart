import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/ui_helpers.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/cards.dart';
import '../../core/widgets/empty_state.dart';
import '../../data/models/location_models.dart';
import '../../state/session_controller.dart';
import '../community/widgets/community_widgets.dart';

class SavedPlacesScreen extends StatelessWidget {
  const SavedPlacesScreen({super.key});

  Future<void> _add(BuildContext context) async {
    final place = await showPlacePicker(
      context,
      title: 'Save a place',
    );
    if (place == null || !context.mounted) return;
    await context.read<SessionController>().savePlace(
          label: place.name,
          address: place.address,
          point: place.point,
          kind: _kindFor(place),
        );
    if (context.mounted) showAppSnack(context, '${place.name} saved.');
  }

  String _kindFor(PlaceSuggestion place) {
    final name = place.name.toLowerCase();
    if (name.contains('airport')) return 'airport';
    if (name.contains('railway') || name.contains('isbt')) return 'station';
    if (name.contains('mall')) return 'mall';
    return 'other';
  }

  IconData _iconFor(String kind) => switch (kind) {
        'airport' => Icons.flight_takeoff_rounded,
        'station' => Icons.train_rounded,
        'mall' => Icons.storefront_rounded,
        _ => Icons.place_outlined,
      };

  Future<void> _remove(BuildContext context, String id, String label) async {
    final confirmed = await showConfirmDialog(
      context,
      title: 'Remove $label?',
      message: 'This place will be removed from your saved list on this device.',
      confirmLabel: 'Remove',
      danger: true,
    );
    if (!confirmed || !context.mounted) return;
    await context.read<SessionController>().removePlace(id);
  }

  @override
  Widget build(BuildContext context) {
    final session = context.watch<SessionController>();
    final places = session.savedPlaces;

    return ChalooPage(
      bottomBar: BottomCta(
        child: PrimaryButton(
          label: 'Save a place',
          icon: Icons.add_location_alt_outlined,
          onPressed: () => _add(context),
        ),
        note: 'Saved locally on this device. Your home address is never shown publicly.',
      ),
      child: Column(
        children: [
          ChalooAppBar(
            title: 'Saved places',
            subtitle:
                '${places.length} place${places.length == 1 ? '' : 's'} on this device',
            actions: [
              CircleIconButton(
                icon: Icons.add_rounded,
                filled: true,
                tooltip: 'Add place',
                onPressed: () => _add(context),
              ),
            ],
          ),
          Expanded(
            child: places.isEmpty
                ? EmptyState(
                    icon: Icons.bookmark_border_rounded,
                    title: 'No saved places',
                    message:
                        'Save home, work or frequent pickup points for faster booking.',
                    actionLabel: 'Save a place',
                    onAction: () => _add(context),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                    children: [
                      for (final place in places) ...[
                        ChalooCard(
                          padding: const EdgeInsets.all(14),
                          child: Row(
                            children: [
                              Container(
                                width: 40,
                                height: 40,
                                decoration: BoxDecoration(
                                  color: AppColors.orange.withValues(alpha: 0.09),
                                  borderRadius: BorderRadius.circular(11),
                                ),
                                child: Icon(
                                  _iconFor(place.kind),
                                  size: 19,
                                  color: AppColors.orange,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      place.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.bodyStrong.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      place.address,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: AppTextStyles.caption.copyWith(
                                        fontSize: 10.5,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Remove',
                                icon: const Icon(
                                  Icons.delete_outline_rounded,
                                  size: 19,
                                  color: AppColors.textMuted,
                                ),
                                onPressed: () =>
                                    _remove(context, place.id, place.label),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 9),
                      ],
                      const SizedBox(height: 8),
                      const InfoBanner(
                        icon: Icons.visibility_off_outlined,
                        message:
                            'Only you can see saved places. They are used to prefill pickups and are never exposed to co-passengers.',
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
