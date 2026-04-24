import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:distribpay/core/api/api_client.dart';
import 'package:distribpay/shared/widgets/app_error_view.dart';
import 'package:distribpay/shared/widgets/app_loader.dart';

import '../../data/models/group_model.dart';
import '../providers/group_members_provider.dart';
import 'group_join_page.dart';

const Color _bg = Color(0xFF09111F);
const Color _bgTop = Color(0xFF0B1424);
const Color _bgBottom = Color(0xFF101A2E);
const Color _card = Color(0xFF131C26);
const Color _cardSoft = Color(0xFF101925);

class GroupMembersPage extends ConsumerStatefulWidget {
  final String token;
  final GroupModel group;

  const GroupMembersPage({
    super.key,
    required this.token,
    required this.group,
  });

  @override
  ConsumerState<GroupMembersPage> createState() => _GroupMembersPageState();
}

class _GroupMembersPageState extends ConsumerState<GroupMembersPage> {
  GroupMembersParams get _params => GroupMembersParams(
        token: widget.token,
        group: widget.group,
      );

  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(groupMembersProvider(_params).notifier).load(),
    );
  }

  String _safeText(String? value, {String fallback = '-'}) {
    final v = value?.trim() ?? '';
    return v.isEmpty ? fallback : v;
  }

  String _prettyRole(String value) {
    switch (value.toUpperCase()) {
      case 'ADMIN':
        return 'Admin';
      case 'SECRETARY':
        return 'Secrétaire';
      case 'SUB_SECRETARY':
        return 'Sous-secrétaire';
      case 'MEMBER':
        return 'Membre';
      default:
        return value;
    }
  }

  String _prettyInviteMode(String value) {
    switch (value.toUpperCase()) {
      case 'LINK_ONLY':
        return 'Par lien';
      case 'INVITE_ONLY':
        return 'Sur invitation';
      case 'CLOSED':
        return 'Fermé';
      default:
        return value.isEmpty ? 'Non défini' : value;
    }
  }

  String _formatDateTime(DateTime? value) {
    if (value == null) return '-';
    final d = value.day.toString().padLeft(2, '0');
    final m = value.month.toString().padLeft(2, '0');
    final y = value.year.toString();
    final h = value.hour.toString().padLeft(2, '0');
    final min = value.minute.toString().padLeft(2, '0');
    return '$d/$m/$y à $h:$min';
  }

  Future<void> _regenerateInvite() async {
    try {
      await ref.read(groupMembersProvider(_params).notifier).regenerateInvite();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lien d’invitation régénéré avec succès.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final message =
          ref.read(groupMembersProvider(_params).notifier).cleanError(e);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  Future<void> _copyInviteLink() async {
    try {
      final result = await ref
          .read(groupMembersProvider(_params).notifier)
          .copyInviteLink();

      if (!mounted) return;

      if (result == null || result.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Impossible de récupérer le lien du groupe. Régénérez-le puis réessayez.',
            ),
          ),
        );
        return;
      }

      await Clipboard.setData(ClipboardData(text: result));

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Lien d’invitation copié.'),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final message =
          ref.read(groupMembersProvider(_params).notifier).cleanError(e);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(message)),
      );
    }
  }

  Future<void> _openJoinPage() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const GroupJoinPage(),
      ),
    );

    if (!mounted) return;

    if (result != null) {
      await ref.read(groupMembersProvider(_params).notifier).load();
    }
  }

  Future<void> _openRoleManager({
    required String userId,
    required String memberName,
    required String currentRole,
    required bool isSelf,
  }) async {
    final roles = <String>[
      'ADMIN',
      'SECRETARY',
      'SUB_SECRETARY',
      'MEMBER',
    ];

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: _card,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          top: false,
          child: DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.62,
            minChildSize: 0.45,
            maxChildSize: 0.9,
            builder: (context, scrollController) {
              return SingleChildScrollView(
                controller: scrollController,
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      memberName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      isSelf
                          ? 'Choisissez le rôle de votre compte dans ce groupe.'
                          : 'Choisissez le rôle à attribuer à ce membre.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.68),
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 14),
                    ...roles.map(
                      (role) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: _RoleOptionTile(
                          label: _prettyRole(role),
                          rawRole: role,
                          selected:
                              role.toUpperCase() == currentRole.toUpperCase(),
                          onTap: () async {
                            Navigator.pop(sheetContext);

                            try {
                              await ref
                                  .read(groupMembersProvider(_params).notifier)
                                  .updateMemberRole(
                                    userId: userId,
                                    role: role,
                                  );

                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Rôle mis à jour : ${_prettyRole(role)}',
                                  ),
                                ),
                              );
                            } catch (e) {
                              if (!mounted) return;
                              final message = ref
                                  .read(groupMembersProvider(_params).notifier)
                                  .cleanError(e);

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text(message)),
                              );
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(groupMembersProvider(_params));

    final rawMyRole = _safeText(
      state.groupData?['myRole']?.toString() ?? widget.group.myRole,
      fallback: '',
    );

    final isAdmin = rawMyRole.toUpperCase() == 'ADMIN';

    final membersCount = (state.groupData?['membersCount'] as num?)?.toInt() ??
        state.members.length;

    final maxMembers = (state.groupData?['maxMembers'] as num?)?.toInt() ??
        widget.group.maxMembers;

    final remaining = (maxMembers - membersCount).clamp(0, maxMembers);

    final inviteJoinMode = _safeText(
      state.invite?['joinMode']?.toString(),
      fallback: '',
    );

    final inviteExpiresAt = ref
        .read(groupMembersProvider(_params).notifier)
        .parseDate(
            state.invite?['expiresAt'] ?? state.invite?['inviteExpiresAt']);

    final inviteLinkActive = state.invite?['linkActive'] == true;
    final inviteDisabled = state.invite?['disabled'] == true;
    final inviteExpired = state.invite?['expired'] == true;
    final groupFull = remaining <= 0;

    final inviteEnabled =
        inviteLinkActive && !inviteDisabled && !inviteExpired && !groupFull;

    final visibleInviteLink = state.shareInviteLink.isNotEmpty
        ? state.shareInviteLink
        : _safeText(
            state.invite?['link']?.toString() ??
                state.invite?['url']?.toString() ??
                state.invite?['inviteUrl']?.toString(),
            fallback: '',
          );

    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
        title: const Text(
          'Membres',
          style: TextStyle(
            fontSize: 17.2,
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
        child: SafeArea(
          top: false,
          child: state.loading
              ? const AppLoader()
              : state.error != null
                  ? AppErrorView(
                      message: state.error!,
                      onRetry: () => ref
                          .read(groupMembersProvider(_params).notifier)
                          .load(),
                    )
                  : Stack(
                      children: [
                        RefreshIndicator(
                          onRefresh: () => ref
                              .read(groupMembersProvider(_params).notifier)
                              .load(),
                          child: ListView(
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(14, 8, 14, 20),
                            children: [
                              _InviteShowcaseCard(
                                inviteEnabled: inviteEnabled,
                                inviteJoinMode:
                                    _prettyInviteMode(inviteJoinMode),
                                inviteExpiresAt: inviteExpiresAt == null
                                    ? '-'
                                    : _formatDateTime(inviteExpiresAt),
                                inviteExpired: inviteExpired,
                                inviteDisabled: inviteDisabled,
                                groupFull: groupFull,
                                inviteLink: visibleInviteLink,
                                copying: state.copyingLink,
                                showRegenerate: isAdmin,
                                remaining: remaining,
                                onCopy: _copyInviteLink,
                                onRegenerate: _regenerateInvite,
                                onOpenJoinPage: _openJoinPage,
                              ),
                              const SizedBox(height: 14),
                              _SectionHeader(
                                title: 'Liste des membres',
                                subtitle: isAdmin
                                    ? 'Touchez un membre pour gérer son rôle dans le groupe.'
                                    : 'Retrouvez ici les membres actifs du groupe et leur rôle.',
                              ),
                              const SizedBox(height: 8),
                              if (state.members.isEmpty)
                                const _EmptyMembersCard()
                              else
                                ...state.members.map(
                                  (member) {
                                    final fullName = _safeText(
                                      (member['fullName'] ??
                                              member['full_name'] ??
                                              member['name'])
                                          ?.toString(),
                                      fallback: 'Utilisateur DistribPay',
                                    );

                                    final publicId = _safeText(
                                      (member['publicId'] ??
                                              member['public_id'] ??
                                              member['dp_id'])
                                          ?.toString(),
                                      fallback: '',
                                    );

                                    final rawRole = _safeText(
                                      member['role']?.toString(),
                                      fallback: 'MEMBER',
                                    );

                                    final rawUserId = _safeText(
                                      member['userId']?.toString(),
                                      fallback: '',
                                    );

                                    final isSelf = (member['isMe'] == true) ||
                                        (member['me'] == true);

                                    return Padding(
                                      padding:
                                          const EdgeInsets.only(bottom: 10),
                                      child: _MemberTile(
                                        fullName: fullName,
                                        publicId: publicId,
                                        role: _prettyRole(rawRole),
                                        active: member['active'] != false,
                                        paid: member['paid'] == true,
                                        avatarUrl: ((member['avatarUrl'] ??
                                                        member['avatar_url'])
                                                    ?.toString() ??
                                                '')
                                            .trim(),
                                        isAdminView: isAdmin,
                                        onTap: isAdmin && rawUserId.isNotEmpty
                                            ? () => _openRoleManager(
                                                  userId: rawUserId,
                                                  memberName: fullName,
                                                  currentRole: rawRole,
                                                  isSelf: isSelf,
                                                )
                                            : null,
                                      ),
                                    );
                                  },
                                ),
                            ],
                          ),
                        ),
                        if (state.updatingRole)
                          Positioned.fill(
                            child: Container(
                              color: Colors.black.withValues(alpha: 0.28),
                              child: const Center(
                                child: CircularProgressIndicator(),
                              ),
                            ),
                          ),
                      ],
                    ),
        ),
      ),
    );
  }
}

class _InviteShowcaseCard extends StatelessWidget {
  final bool inviteEnabled;
  final String inviteJoinMode;
  final String inviteExpiresAt;
  final bool inviteExpired;
  final bool inviteDisabled;
  final bool groupFull;
  final String inviteLink;
  final bool copying;
  final bool showRegenerate;
  final int remaining;
  final VoidCallback onCopy;
  final VoidCallback onRegenerate;
  final VoidCallback onOpenJoinPage;

  const _InviteShowcaseCard({
    required this.inviteEnabled,
    required this.inviteJoinMode,
    required this.inviteExpiresAt,
    required this.inviteExpired,
    required this.inviteDisabled,
    required this.groupFull,
    required this.inviteLink,
    required this.copying,
    required this.showRegenerate,
    required this.remaining,
    required this.onCopy,
    required this.onRegenerate,
    required this.onOpenJoinPage,
  });

  @override
  Widget build(BuildContext context) {
    final String stateLabel;
    if (groupFull) {
      stateLabel = 'Groupe complet';
    } else if (inviteExpired) {
      stateLabel = 'Invitation expirée';
    } else if (inviteDisabled) {
      stateLabel = 'Invitation inactive';
    } else if (inviteEnabled) {
      stateLabel = 'Invitation active';
    } else {
      stateLabel = 'Invitation indisponible';
    }

    final shownLink = inviteLink.trim().isEmpty
        ? 'Touchez “Copier” pour récupérer le lien sécurisé.'
        : inviteLink.trim();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF131C26),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                height: 46,
                width: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF58A6FF).withValues(alpha: 0.16),
                ),
                child: const Icon(
                  Icons.person_add_alt_1_rounded,
                  color: Color(0xFF8DC1FF),
                  size: 21,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Inviter un membre',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 14.2,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Places restantes : $remaining',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.66),
                        fontSize: 11.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFF101925),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.05),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  stateLabel,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 12),
                _InviteInfoLine(
                  label: 'Mode',
                  value: inviteJoinMode,
                ),
                const SizedBox(height: 8),
                _InviteInfoLine(
                  label: 'Expiration',
                  value: inviteExpiresAt,
                ),
                const SizedBox(height: 12),
                Text(
                  'Lien du groupe',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.60),
                    fontSize: 10.8,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                SelectableText(
                  shownLink,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.88),
                    fontSize: 11,
                    height: 1.35,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed: copying ? null : onCopy,
              icon: copying
                  ? const SizedBox(
                      height: 16,
                      width: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.copy_rounded, size: 18),
              label: const Text(
                'Copier',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4A7BFF),
                foregroundColor: Colors.white,
                disabledBackgroundColor: Colors.white12,
                disabledForegroundColor: Colors.white54,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
          if (showRegenerate) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: OutlinedButton.icon(
                onPressed: onRegenerate,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text(
                  'Régénérer le lien',
                  style: TextStyle(
                    fontSize: 12.4,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  side: BorderSide(
                    color: Colors.white.withValues(alpha: 0.10),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton.icon(
              onPressed: onOpenJoinPage,
              icon: const Icon(Icons.open_in_new_rounded, size: 18),
              label: const Text(
                'Ouvrir la page d’adhésion',
                style: TextStyle(
                  fontSize: 12.4,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: BorderSide(
                  color: Colors.white.withValues(alpha: 0.10),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InviteInfoLine extends StatelessWidget {
  final String label;
  final String value;

  const _InviteInfoLine({
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 76,
          child: Text(
            label,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.52),
              fontSize: 10.8,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.2,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _MemberTile extends StatelessWidget {
  final String fullName;
  final String publicId;
  final String role;
  final bool active;
  final bool paid;
  final String avatarUrl;
  final bool isAdminView;
  final VoidCallback? onTap;

  const _MemberTile({
    required this.fullName,
    required this.publicId,
    required this.role,
    required this.active,
    required this.paid,
    required this.avatarUrl,
    required this.isAdminView,
    required this.onTap,
  });

  Color _roleColor(String role) {
    switch (role.toUpperCase()) {
      case 'ADMIN':
        return const Color(0xFF58A6FF);
      case 'SECRÉTAIRE':
      case 'SECRETARY':
        return const Color(0xFFFFB020);
      case 'SOUS-SECRÉTAIRE':
      case 'SUB_SECRETARY':
        return const Color(0xFFB388FF);
      case 'MEMBRE':
      case 'MEMBER':
        return const Color(0xFF7C5CFF);
      default:
        return const Color(0xFF7C5CFF);
    }
  }

  String _initialsFromName(String value) {
    final parts = value
        .trim()
        .split(RegExp(r'\s+'))
        .where((e) => e.trim().isNotEmpty)
        .toList();

    if (parts.isEmpty) return 'U';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }

    final first = parts.first.substring(0, 1).toUpperCase();
    final last = parts.last.substring(0, 1).toUpperCase();
    return '$first$last';
  }

  String _resolveAvatarUrl(String raw) {
    final value = raw.trim();
    if (value.isEmpty) return '';

    final lower = value.toLowerCase();

    if (lower.startsWith('http://') || lower.startsWith('https://')) {
      return value;
    }

    if (value.startsWith('/')) {
      return '${ApiClient.baseUrl}$value';
    }

    if (value.startsWith('uploads/')) {
      return '${ApiClient.baseUrl}/$value';
    }

    return value;
  }

  @override
  Widget build(BuildContext context) {
    final roleColor = _roleColor(role);
    final resolvedAvatarUrl = _resolveAvatarUrl(avatarUrl);
    final hasAvatar = resolvedAvatarUrl.isNotEmpty;

    return Material(
      color: const Color(0xFF131C26),
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.06),
            ),
          ),
          child: Row(
            children: [
              Container(
                height: 46,
                width: 46,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.06),
                ),
                clipBehavior: Clip.antiAlias,
                child: hasAvatar
                    ? Image.network(
                        resolvedAvatarUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) {
                          return Center(
                            child: Text(
                              _initialsFromName(fullName),
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          );
                        },
                      )
                    : Center(
                        child: Text(
                          _initialsFromName(fullName),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      fullName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.6,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      publicId.isEmpty
                          ? (active ? 'Membre actif' : 'Membre inactif')
                          : publicId,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.62),
                        fontSize: 11.1,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: roleColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: roleColor.withValues(alpha: 0.22),
                      ),
                    ),
                    child: Text(
                      role,
                      style: TextStyle(
                        color: roleColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    paid ? 'A cotisé' : 'Pas encore cotisé',
                    style: TextStyle(
                      color: paid
                          ? const Color(0xFF16C47F)
                          : Colors.white.withValues(alpha: 0.52),
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              if (isAdminView) ...[
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right_rounded,
                  color: Colors.white.withValues(alpha: 0.52),
                  size: 20,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _RoleOptionTile extends StatelessWidget {
  final String label;
  final String rawRole;
  final bool selected;
  final VoidCallback onTap;

  const _RoleOptionTile({
    required this.label,
    required this.rawRole,
    required this.selected,
    required this.onTap,
  });

  Color _colorOf(String role) {
    switch (role.toUpperCase()) {
      case 'ADMIN':
        return const Color(0xFF58A6FF);
      case 'SECRETARY':
        return const Color(0xFFFFB020);
      case 'SUB_SECRETARY':
        return const Color(0xFFB388FF);
      case 'MEMBER':
        return const Color(0xFF7C5CFF);
      default:
        return const Color(0xFF7C5CFF);
    }
  }

  @override
  Widget build(BuildContext context) {
    final color = _colorOf(rawRole);

    return Material(
      color: _cardSoft,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? color.withValues(alpha: 0.45)
                  : Colors.white.withValues(alpha: 0.05),
            ),
          ),
          child: Row(
            children: [
              Container(
                height: 11,
                width: 11,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: color,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (selected)
                Icon(
                  Icons.check_circle_rounded,
                  color: color,
                  size: 18,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyMembersCard extends StatelessWidget {
  const _EmptyMembersCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF131C26),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.06),
        ),
      ),
      child: Column(
        children: [
          Container(
            height: 54,
            width: 54,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.05),
            ),
            child: const Icon(
              Icons.groups_rounded,
              color: Colors.white,
              size: 26,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Aucun membre trouvé',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14.2,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Les membres du groupe apparaîtront ici dès qu’ils auront rejoint l’espace.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.70),
              fontSize: 11.6,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;

  const _SectionHeader({
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          subtitle,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.64),
            fontSize: 11,
            height: 1.3,
          ),
        ),
      ],
    );
  }
}
