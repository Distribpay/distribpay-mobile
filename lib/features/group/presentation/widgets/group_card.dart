import 'package:flutter/material.dart';

import '../../data/models/group_model.dart';

class GroupCard extends StatelessWidget {
  final GroupModel group;
  final VoidCallback onTap;

  const GroupCard({
    super.key,
    required this.group,
    required this.onTap,
  });

  String _safeText(String value, {String fallback = '-'}) {
    final v = value.trim();
    return v.isEmpty ? fallback : v;
  }

  String _safeNullableText(String? value, {String fallback = '-'}) {
    final v = value?.trim() ?? '';
    return v.isEmpty ? fallback : v;
  }

  Color _statusColor(String status) {
    switch (status.toUpperCase()) {
      case 'ACTIVE':
        return const Color(0xFF16C47F);
      case 'FILLING':
        return const Color(0xFFFFB020);
      case 'DRAFT':
        return const Color(0xFF8E8E93);
      case 'SUSPENDED':
        return const Color(0xFFE53935);
      case 'CLOSED':
      case 'ARCHIVED':
        return const Color(0xFF7A7A7A);
      default:
        return const Color(0xFF58A6FF);
    }
  }

  String _prettyType(String type) {
    switch (type.toUpperCase()) {
      case 'TONTINE':
        return 'Tontine';
      case 'COLLECTIVE':
        return 'Collectif';
      default:
        return type;
    }
  }

  String _prettyRole(String role) {
    switch (role.toUpperCase()) {
      case 'ADMIN':
        return 'Admin';
      case 'SECRETARY':
        return 'Secrétaire';
      case 'MEMBER':
        return 'Membre';
      default:
        return role;
    }
  }

  String _prettyStatus(String status) {
    switch (status.toUpperCase()) {
      case 'ACTIVE':
        return 'Actif';
      case 'FILLING':
        return 'Remplissage';
      case 'DRAFT':
        return 'Brouillon';
      case 'SUSPENDED':
        return 'Suspendu';
      case 'CLOSED':
        return 'Fermé';
      case 'ARCHIVED':
        return 'Archivé';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    final groupName = _safeText(group.name, fallback: 'Groupe');
    final groupId = _safeText(group.groupId);
    final rawStatus = _safeNullableText(group.status);
    final rawRole = _safeNullableText(group.myRole);
    final rawType = _safeNullableText(group.type);

    final status = _prettyStatus(rawStatus);
    final role = _prettyRole(rawRole);
    final type = _prettyType(rawType);

    final statusColor = _statusColor(rawStatus);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        splashColor: Colors.white.withValues(alpha: 0.05),
        highlightColor: Colors.white.withValues(alpha: 0.03),
        child: Ink(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color(0xFF16202B),
                Color(0xFF111923),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: Colors.white.withValues(alpha: 0.07),
            ),
            boxShadow: const [
              BoxShadow(
                blurRadius: 14,
                offset: Offset(0, 6),
                color: Color(0x16000000),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  height: 46,
                  width: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF6979FF),
                        Color(0xFF3E49B8),
                      ],
                    ),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.16),
                      width: 1.2,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        blurRadius: 10,
                        offset: Offset(0, 4),
                        color: Color(0x1F1822A8),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.groups_rounded,
                    size: 22,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        groupName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          height: 1.08,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'ID: $groupId',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.2,
                          color: Colors.white.withValues(alpha: 0.60),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (rawStatus != '-')
                            _InfoChip(
                              label: status,
                              color: statusColor,
                            ),
                          if (rawRole != '-')
                            const _InfoChip(
                              label: 'Admin',
                              color: Color(0xFF58A6FF),
                              useGivenLabelDirectly: false,
                            ),
                          if (rawRole != '-' &&
                              rawRole.toUpperCase() != 'ADMIN')
                            _InfoChip(
                              label: role,
                              color: const Color(0xFF58A6FF),
                            ),
                          if (rawType != '-')
                            _InfoChip(
                              label: type,
                              color: const Color(0xFF8B6CFF),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  height: 34,
                  width: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withValues(alpha: 0.05),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.06),
                    ),
                  ),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 19,
                    color: Colors.white.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;
  final Color color;
  final bool useGivenLabelDirectly;

  const _InfoChip({
    required this.label,
    required this.color,
    this.useGivenLabelDirectly = true,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: color.withValues(alpha: 0.24),
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.4,
          fontWeight: FontWeight.w700,
          color: color,
          height: 1.0,
        ),
      ),
    );
  }
}
