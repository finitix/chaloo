import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../core/routing/app_router.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/ui_helpers.dart';
import '../../core/widgets/app_scaffold.dart';
import '../../core/widgets/buttons.dart';
import '../../core/widgets/cards.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/inputs.dart';
import '../../state/app_controller.dart';
import 'airpool_widgets.dart';

class AirpoolFindScreen extends StatefulWidget {
  const AirpoolFindScreen({super.key});

  @override
  State<AirpoolFindScreen> createState() => _AirpoolFindScreenState();
}

class _AirpoolFindScreenState extends State<AirpoolFindScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppController>(
      builder: (context, app, _) {
        final mine = app.myAirpoolRequest;
        final requests = app.airpoolRequests
            .where((request) => !request.isMine(app.meId))
            .where((request) {
          if (_query.trim().isEmpty) return true;
          final query = _query.toLowerCase();
          return request.creatorName.toLowerCase().contains(query) ||
              request.flightNumber.toLowerCase().contains(query) ||
              request.airport.toLowerCase().contains(query) ||
              request.finalDestination.toLowerCase().contains(query);
        }).toList();

        if (mine != null) {
          requests.sort(
            (a, b) => app
                .airpoolCompatibility(mine, b)
                .compareTo(app.airpoolCompatibility(mine, a)),
          );
        } else {
          requests.sort((a, b) => a.travelDate.compareTo(b.travelDate));
        }

        return ChalooPage(
          bottomBar: BottomCta(
            child: PrimaryButton(
              label: mine == null
                  ? 'Create your Airpool request'
                  : 'View your request',
              icon: mine == null
                  ? Icons.add_road_rounded
                  : Icons.flight_takeoff_rounded,
              onPressed: () => context.push(
                mine == null
                    ? AppRoutes.airpoolCreate
                    : AppRoutes.airpoolDetails(mine.id),
              ),
            ),
            note: 'Compatibility is a local estimate based on flight, area and timing.',
          ),
          child: Column(
            children: [
              ChalooAppBar(
                title: 'Find companions',
                subtitle: mine == null
                    ? 'All airport pools'
                    : '${mine.flightNumber} • ${Formatters.dayMonth(mine.travelDate)}',
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 2, 20, 12),
                child: SearchInput(
                  controller: _search,
                  hint: 'Search flight, area or name',
                  onChanged: (value) =>
                      setState(() => _query = value.trim()),
                ),
              ),
              Expanded(
                child: requests.isEmpty
                    ? EmptyState(
                        icon: _query.isEmpty
                            ? Icons.flight_land_rounded
                            : Icons.search_off_rounded,
                        title: _query.isEmpty
                            ? 'No airport pools yet'
                            : 'No matches',
                        message: _query.isEmpty
                            ? 'Create a request and other travellers landing nearby can find you.'
                            : 'Try another flight number, area or name.',
                        actionLabel: _query.isEmpty && mine == null
                            ? 'Create request'
                            : null,
                        onAction: _query.isEmpty && mine == null
                            ? () => context.push(AppRoutes.airpoolCreate)
                            : null,
                      )
                    : ListView(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                        children: [
                          if (mine == null) ...[
                            const InfoBanner(
                              icon: Icons.auto_awesome_rounded,
                              color: AppColors.info,
                              message:
                                  'Create your own arrival request to unlock compatibility scores.',
                            ),
                            const SizedBox(height: 14),
                          ] else ...[
                            _MatchSummary(
                              count: requests
                                  .where((request) =>
                                      app.airpoolCompatibility(mine, request) >=
                                      70)
                                  .length,
                              flight: mine.flightNumber,
                            ),
                            const SizedBox(height: 14),
                          ],
                          for (final request in requests) ...[
                            AirpoolRequestCard(
                              request: request,
                              mine: false,
                              compatibility: mine == null
                                  ? null
                                  : app.airpoolCompatibility(mine, request),
                              status: app.airpoolStatus(request.id),
                              onTap: () => context.push(
                                AppRoutes.airpoolDetails(request.id),
                              ),
                              onConnect: () async {
                                final result = await app.connectAirpool(request);
                                if (!context.mounted) return;
                                showAppSnack(
                                  context,
                                  result.message,
                                  error: !result.ok,
                                );
                              },
                            ),
                            const SizedBox(height: 10),
                          ],
                          const SizedBox(height: 8),
                          const InfoBanner(
                            icon: Icons.info_outline_rounded,
                            message:
                                'Compatibility looks at flight number, airport, destination, date and budget. It is not a safety or identity check.',
                          ),
                        ],
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MatchSummary extends StatelessWidget {
  final int count;
  final String flight;

  const _MatchSummary({required this.count, required this.flight});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: AppColors.orange.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.orange.withValues(alpha: 0.26)),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.auto_awesome_rounded,
            color: AppColors.orange,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  count == 0
                      ? 'No strong matches yet'
                      : '$count strong match${count == 1 ? '' : 'es'} found',
                  style: AppTextStyles.bodyStrong.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Ranked against your $flight request',
                  style: AppTextStyles.caption.copyWith(fontSize: 10.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
