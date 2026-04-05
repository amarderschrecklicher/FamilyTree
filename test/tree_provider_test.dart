import 'package:flutter_test/flutter_test.dart';
import 'package:family_tree/providers/tree_provider.dart';
import 'package:family_tree/models/member.dart';

void main() {
  group('TreeProvider', () {
    late TreeProvider treeProvider;

    setUp(() {
      treeProvider = TreeProvider();
    });

    test('can create a tree', () {
      final tree = treeProvider.createTree('Test Family', 'user1');
      expect(tree.name, 'Test Family');
      expect(tree.ownerId, 'user1');
      expect(treeProvider.currentTree, tree);
    });

    test('can add a member', () {
      treeProvider.createTree('Test Family', 'user1');
      final member = treeProvider.addMember(
        firstName: 'John',
        lastName: 'Doe',
        gender: Gender.male,
      );
      expect(member.fullName, 'John Doe');
      expect(treeProvider.allMembers.length, 1);
    });

    test('can add child to a member', () {
      treeProvider.createTree('Test', 'user1');
      final parent = treeProvider.addMember(
        firstName: 'John',
        lastName: 'Doe',
        gender: Gender.male,
      );
      final child = treeProvider.addChild(
        parentId: parent.id,
        firstName: 'Jane',
        lastName: 'Doe',
        gender: Gender.female,
      );
      expect(child.fatherId, parent.id);
      expect(parent.childrenIds, contains(child.id));
    });

    test('ancestor and descendant depth queries work', () {
      treeProvider.createTree('Test', 'user1');
      final grandpa = treeProvider.addMember(
        firstName: 'Grand', lastName: 'Pa', gender: Gender.male,
      );
      final father = treeProvider.addChild(
        parentId: grandpa.id,
        firstName: 'Father', lastName: 'Pa', gender: Gender.male,
      );
      final son = treeProvider.addChild(
        parentId: father.id,
        firstName: 'Son', lastName: 'Pa', gender: Gender.male,
      );

      final ancestors = treeProvider.getAncestors(son.id, -1);
      expect(ancestors.length, 2); // father + grandpa

      final descendants = treeProvider.getDescendants(grandpa.id, -1);
      expect(descendants.length, 2); // father + son

      final limited = treeProvider.getAncestors(son.id, 1);
      expect(limited.length, 1); // only father
    });
  });
}
