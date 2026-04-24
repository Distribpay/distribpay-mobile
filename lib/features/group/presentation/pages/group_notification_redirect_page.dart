import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/services/group_notification_redirect_resolver.dart';
import '../providers/group_details_data_provider.dart' as group_data;
import 'group_advances_page.dart';
import 'group_contributions_overview_page.dart';
import 'group_cycles_page.dart';
import 'group_details_page.dart';
import 'group_history_page.dart';

class GroupNotificationRedirectArgs {
  final String token;
  final GroupNotificationRedirectTarget target;

  const GroupNotificationRedirectArgs({
    required this.token,
    required this.target,
  });
}

class GroupNotificationRedirectPage extends ConsumerStatefulWidget {
  final GroupNotificationRedirectArgs args;

  const GroupNotificationRedirectPage({
    super.key,
    required this.args,
  });

  @override
  ConsumerState<GroupNotificationRedirectPage> createState() =>
      _GroupNotificationRedirectPageState();
}

class _GroupNotificationRedirectPageState
    extends ConsumerState<GroupNotificationRedirectPage> {
  static const Color _bg = Color(0xFF09111F);
  static const Color _bgTop = Color(0xFF0B1424);
  static const Color _bgBottom = Color(0xFF101A2E);

  bool _redirected = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _tryRedirect();
  }

  Future<void> _tryRedirect() async {
    if (_redirected) return;
    _redirected = true;

    try {
      final group = await ref.read(
        group_data
            .groupDetailsProvider(
              group_data.GroupDetailsParams(
                token: widget.args.token,
                groupId: widget.args.target.groupId,
              ),
            )
            .future,
      );

      if (!mounted) return;

      late final Widget page;

      switch (widget.args.target.destination) {
        case GroupNotificationDestination.contributionsOverview:
          page = GroupContributionsOverviewPage(
            token: widget.args.token,
            group: group,
          );
          break;

        case GroupNotificationDestination.cycles:
          page = GroupCyclesPage(
            token: widget.args.token,
            group: group,
          );
          break;

        case GroupNotificationDestination.advances:
          page = GroupAdvancesPage(
            token: widget.args.token,
            group: group,
          );
          break;

        case GroupNotificationDestination.details:
          page = GroupDetailsPage(
            token: widget.args.token,
            group: group,
          );
          break;

        case GroupNotificationDestination.history:
          page = GroupHistoryPage(
            token: widget.args.token,
            group: group,
          );
          break;
      }

      await Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => page),
      );
    } catch (_) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible d’ouvrir le groupe concerné.'),
        ),
      );

      Navigator.of(context).maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = (widget.args.target.title ?? '').trim();
    final message = (widget.args.target.message ?? '').trim();

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        title: const Text(
          'Ouverture du groupe',
          style: TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [_bgTop, _bgBottom],
          ),
        ),
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFF131C26),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.06),
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    height: 56,
                    width: 56,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: const Color(0xFF4A7BFF).withValues(alpha: 0.14),
                    ),
                    child: const SizedBox(
                      height: 24,
                      width: 24,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          Color(0xFF8DB4FF),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Chargement du groupe',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.args.target.groupId.trim().isEmpty
                        ? 'Ouverture en cours...'
                        : 'Groupe : ${widget.args.target.groupId.trim().toUpperCase()}',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.72),
                      fontSize: 11.6,
                      height: 1.35,
                    ),
                  ),
                  if (title.isNotEmpty || message.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.04),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (title.isNotEmpty)
                            Text(
                              title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12.2,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          if (title.isNotEmpty && message.isNotEmpty)
                            const SizedBox(height: 4),
                          if (message.isNotEmpty)
                            Text(
                              message,
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.70),
                                fontSize: 11.2,
                                height: 1.32,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
