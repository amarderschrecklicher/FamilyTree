import 'package:flutter/material.dart';
import '../../models/member.dart';

class MemberNode extends StatelessWidget {
  final Member member;
  final bool isFocused;
  final bool isClaimed;
  final VoidCallback onTap;
  final VoidCallback? onDoubleTap;

  static const double width = 160;
  static const double height = 90;

  const MemberNode({
    super.key,
    required this.member,
    this.isFocused = false,
    this.isClaimed = false,
    required this.onTap,
    this.onDoubleTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isMale = member.gender == Gender.male;
    final baseColor = isMale
        ? const Color(0xFF42A5F5)
        : const Color(0xFFEF5350);

    return GestureDetector(
      onTap: onTap,
      onDoubleTap: onDoubleTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: width,
        height: height,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              baseColor.withAlpha(230),
              baseColor.withAlpha(180),
            ],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isFocused
                ? theme.colorScheme.primary
                : Colors.white.withAlpha(80),
            width: isFocused ? 3 : 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: isFocused
                  ? theme.colorScheme.primary.withAlpha(100)
                  : Colors.black26,
              blurRadius: isFocused ? 12 : 6,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    isMale ? Icons.person : Icons.person_outline,
                    color: Colors.white,
                    size: 18,
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      member.fullName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                    ),
                  ),
                ],
              ),
              if (member.dateOfBirth != null) ...[
                const SizedBox(height: 4),
                Text(
                  '${member.dateOfBirth!.year}${member.dateOfDeath != null ? ' - ${member.dateOfDeath!.year}' : ''}',
                  style: TextStyle(
                    color: Colors.white.withAlpha(200),
                    fontSize: 11,
                  ),
                ),
              ],
              if (isClaimed) ...[
                const SizedBox(height: 2),
                Icon(
                  Icons.verified,
                  color: Colors.white.withAlpha(220),
                  size: 14,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
