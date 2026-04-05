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

    group('Relationship Validation', () {
      test('prevents circular parent-child', () {
        treeProvider.createTree('Test', 'user1');
        final grandpa = treeProvider.addMember(
          firstName: 'Grand', lastName: 'Pa', gender: Gender.male,
        );
        final father = treeProvider.addChild(
          parentId: grandpa.id,
          firstName: 'Father', lastName: 'Pa', gender: Gender.male,
        );

        // Trying to make grandpa a child of father (circular)
        final error = treeProvider.validateRelationship(
          sourceId: father.id,
          targetId: grandpa.id,
          relationshipType: 'child',
        );
        expect(error, isNotNull);
        expect(error, contains('circular'));
      });

      test('prevents spouse with own parent', () {
        treeProvider.createTree('Test', 'user1');
        final father = treeProvider.addMember(
          firstName: 'Father', lastName: 'Test', gender: Gender.male,
        );
        final child = treeProvider.addChild(
          parentId: father.id,
          firstName: 'Child', lastName: 'Test', gender: Gender.female,
        );

        final error = treeProvider.validateRelationship(
          sourceId: child.id,
          targetId: father.id,
          relationshipType: 'spouse',
        );
        expect(error, isNotNull);
      });

      test('allows valid relationships', () {
        treeProvider.createTree('Test', 'user1');
        final person1 = treeProvider.addMember(
          firstName: 'Person', lastName: 'One', gender: Gender.male,
        );
        final person2 = treeProvider.addMember(
          firstName: 'Person', lastName: 'Two', gender: Gender.female,
        );

        expect(
          treeProvider.validateRelationship(
            sourceId: person1.id,
            targetId: person2.id,
            relationshipType: 'spouse',
          ),
          isNull,
        );
      });
    });

    group('Unlink Relationships', () {
      test('can unlink parent', () {
        treeProvider.createTree('Test', 'user1');
        final father = treeProvider.addMember(
          firstName: 'Father', lastName: 'Test', gender: Gender.male,
        );
        final child = treeProvider.addChild(
          parentId: father.id,
          firstName: 'Child', lastName: 'Test', gender: Gender.male,
        );

        expect(child.fatherId, father.id);
        treeProvider.unlinkParent(child.id, father.id);
        expect(child.fatherId, isNull);
        expect(father.childrenIds, isNot(contains(child.id)));
      });

      test('can unlink spouse', () {
        treeProvider.createTree('Test', 'user1');
        final husband = treeProvider.addMember(
          firstName: 'Husband', lastName: 'Test', gender: Gender.male,
        );
        final wife = treeProvider.addSpouse(
          memberId: husband.id,
          firstName: 'Wife', lastName: 'Test', gender: Gender.female,
        );

        expect(husband.spouseId, wife.id);
        treeProvider.unlinkSpouse(husband.id);
        expect(husband.spouseId, isNull);
        expect(wife.spouseId, isNull);
      });
    });

    group('Relationship Path Finder', () {
      test('finds direct parent', () {
        treeProvider.createTree('Test', 'user1');
        final father = treeProvider.addMember(
          firstName: 'Father', lastName: 'Test', gender: Gender.male,
        );
        final child = treeProvider.addChild(
          parentId: father.id,
          firstName: 'Child', lastName: 'Test', gender: Gender.male,
        );

        final path = treeProvider.findRelationshipPath(child.id, father.id);
        expect(path, isNotNull);
        expect(path!.shortLabel, 'Father');
      });

      test('finds grandfather', () {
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

        final path = treeProvider.findRelationshipPath(son.id, grandpa.id);
        expect(path, isNotNull);
        expect(path!.shortLabel, contains('Grandfather'));
      });

      test('finds sibling', () {
        treeProvider.createTree('Test', 'user1');
        final father = treeProvider.addMember(
          firstName: 'Father', lastName: 'Test', gender: Gender.male,
        );
        final child1 = treeProvider.addChild(
          parentId: father.id,
          firstName: 'Child1', lastName: 'Test', gender: Gender.male,
        );
        final child2 = treeProvider.addChild(
          parentId: father.id,
          firstName: 'Child2', lastName: 'Test', gender: Gender.female,
        );

        final path = treeProvider.findRelationshipPath(child1.id, child2.id);
        expect(path, isNotNull);
        expect(path!.shortLabel, 'Sister');
      });

      test('returns null for unconnected members', () {
        treeProvider.createTree('Test', 'user1');
        final person1 = treeProvider.addMember(
          firstName: 'Person', lastName: 'One', gender: Gender.male,
        );
        final person2 = treeProvider.addMember(
          firstName: 'Person', lastName: 'Two', gender: Gender.female,
        );

        final path = treeProvider.findRelationshipPath(person1.id, person2.id);
        expect(path, isNull);
      });
    });
  });
}
