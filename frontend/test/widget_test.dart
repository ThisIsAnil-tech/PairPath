import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/models/models.dart';

void main() {
  test('User model serialization and parsing test', () {
    final user = User(
      uid: 'alice_uid',
      name: 'Alice Henderson',
      phone: '+1111111111',
      battery: '85',
      profilePic: 'https://images.unsplash.com/photo-1494790108377-be9c29b29330?w=150',
    );

    expect(user.uid, 'alice_uid');
    expect(user.name, 'Alice Henderson');
    expect(user.phone, '+1111111111');
    expect(user.battery, '85');

    // Test toJson
    final json = user.toJson();
    expect(json['uid'], 'alice_uid');
    expect(json['name'], 'Alice Henderson');
    expect(json['phone'], '+1111111111');
    expect(json['battery'], '85');

    // Test fromJson
    final parsedUser = User.fromJson(json);
    expect(parsedUser.uid, 'alice_uid');
    expect(parsedUser.name, 'Alice Henderson');
    expect(parsedUser.phone, '+1111111111');
    expect(parsedUser.battery, '85');
  });
}
