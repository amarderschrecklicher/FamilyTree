import 'dart:math' as math;
import '../../models/member.dart';
import '../../providers/tree_provider.dart';

/// Positions for each member node in the tree layout
class NodePosition {
  final String memberId;
  double x;
  double y;

  NodePosition({required this.memberId, required this.x, required this.y});
}

/// Calculates layout positions for a family tree
class TreeLayoutEngine {
  static const double nodeWidth = 160;
  static const double nodeHeight = 90;
  static const double horizontalSpacing = 40;
  static const double verticalSpacing = 100;
  static const double spouseGap = 20;

  final TreeProvider treeProvider;

  TreeLayoutEngine(this.treeProvider);

  /// Compute the positions of all visible members
  Map<String, NodePosition> computeLayout(List<Member> visibleMembers) {
    if (visibleMembers.isEmpty) return {};

    final positions = <String, NodePosition>{};
    final visited = <String>{};

    // Find root members (those without parents in the visible set)
    final visibleIds = visibleMembers.map((m) => m.id).toSet();
    final roots = visibleMembers.where((m) {
      final hasVisibleFather =
          m.fatherId != null && visibleIds.contains(m.fatherId);
      final hasVisibleMother =
          m.motherId != null && visibleIds.contains(m.motherId);
      return !hasVisibleFather && !hasVisibleMother;
    }).toList();

    // Remove spouses from roots if their partner is already a root
    final rootIds = roots.map((r) => r.id).toSet();
    final filteredRoots = roots.where((r) {
      if (r.spouseId != null && rootIds.contains(r.spouseId)) {
        // Keep the one that appears first (by gender priority: male first)
        final spouse = visibleMembers.firstWhere((m) => m.id == r.spouseId);
        return r.gender == Gender.male ||
            (r.gender == spouse.gender &&
                r.id.compareTo(spouse.id) < 0);
      }
      return true;
    }).toList();

    if (filteredRoots.isEmpty && visibleMembers.isNotEmpty) {
      // Fallback: use first member
      _layoutSubtree(visibleMembers.first, 0, 0, positions, visited,
          visibleIds);
    } else {
      double xOffset = 0;
      for (final root in filteredRoots) {
        final width = _layoutSubtree(
            root, xOffset, 0, positions, visited, visibleIds);
        xOffset += width + horizontalSpacing * 2;
      }
    }

    // Center the layout around (0, 0)
    if (positions.isNotEmpty) {
      double minX = double.infinity, maxX = double.negativeInfinity;
      double minY = double.infinity, maxY = double.negativeInfinity;
      for (final pos in positions.values) {
        minX = math.min(minX, pos.x);
        maxX = math.max(maxX, pos.x + nodeWidth);
        minY = math.min(minY, pos.y);
        maxY = math.max(maxY, pos.y + nodeHeight);
      }
      final centerX = (minX + maxX) / 2;
      final centerY = (minY + maxY) / 2;
      for (final pos in positions.values) {
        pos.x -= centerX;
        pos.y -= centerY;
      }
    }

    return positions;
  }

  /// Layout a subtree rooted at [member], returns the width used
  double _layoutSubtree(
    Member member,
    double xStart,
    double yLevel,
    Map<String, NodePosition> positions,
    Set<String> visited,
    Set<String> visibleIds,
  ) {
    if (visited.contains(member.id)) return 0;
    visited.add(member.id);

    // Get visible children
    final children = member.childrenIds
        .where((id) => visibleIds.contains(id) && !visited.contains(id))
        .map((id) => treeProvider.getMember(id))
        .whereType<Member>()
        .toList();

    // Remove duplicates (children shared with spouse)
    final uniqueChildren = <Member>[];
    final seenChildIds = <String>{};
    for (final child in children) {
      if (!seenChildIds.contains(child.id)) {
        seenChildIds.add(child.id);
        uniqueChildren.add(child);
      }
    }

    final hasSpouse = member.spouseId != null &&
        visibleIds.contains(member.spouseId) &&
        !visited.contains(member.spouseId);

    double coupleWidth = nodeWidth;
    if (hasSpouse) {
      coupleWidth = nodeWidth * 2 + spouseGap;
    }

    if (uniqueChildren.isEmpty) {
      // Leaf node
      positions[member.id] = NodePosition(
        memberId: member.id,
        x: xStart,
        y: yLevel,
      );

      if (hasSpouse) {
        visited.add(member.spouseId!);
        positions[member.spouseId!] = NodePosition(
          memberId: member.spouseId!,
          x: xStart + nodeWidth + spouseGap,
          y: yLevel,
        );
      }

      return coupleWidth;
    }

    // Layout children first to determine total width
    double childXStart = xStart;
    double totalChildrenWidth = 0;
    final childWidths = <double>[];

    for (int i = 0; i < uniqueChildren.length; i++) {
      final childWidth = _layoutSubtree(
        uniqueChildren[i],
        childXStart,
        yLevel + nodeHeight + verticalSpacing,
        positions,
        visited,
        visibleIds,
      );
      childWidths.add(childWidth);
      totalChildrenWidth += childWidth;
      if (i < uniqueChildren.length - 1) {
        totalChildrenWidth += horizontalSpacing;
      }
      childXStart += childWidth + horizontalSpacing;
    }

    // Center parent(s) above children
    final totalWidth = math.max(coupleWidth, totalChildrenWidth);
    final parentX = xStart + (totalWidth - coupleWidth) / 2;

    positions[member.id] = NodePosition(
      memberId: member.id,
      x: parentX,
      y: yLevel,
    );

    if (hasSpouse) {
      visited.add(member.spouseId!);
      positions[member.spouseId!] = NodePosition(
        memberId: member.spouseId!,
        x: parentX + nodeWidth + spouseGap,
        y: yLevel,
      );
    }

    return totalWidth;
  }
}
