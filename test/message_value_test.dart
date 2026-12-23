import 'dart:convert';

import 'package:dox_validation/dox_validation.dart';
import 'package:test/test.dart';

/// Counts how often a message asks for its text.
class _Counted {
  int calls = 0;

  @override
  String toString() {
    calls++;
    return 'counted';
  }
}

/// The text of a bad value in a message.
void main() {
  String messageOf(Object? value, {String message = 'Bad: {value}'}) =>
      MessageResolver().format(message, <String, Object?>{'value': value});

  Object? lists(int levels) {
    Object? value = 1;
    for (int i = 0; i < levels; i++) {
      value = <Object?>[value];
    }
    return value;
  }

  Object? maps(int levels) {
    Object? value = 1;
    for (int i = 0; i < levels; i++) {
      value = <String, Object?>{'a': value};
    }
    return value;
  }

  test('a very deep value fails a schema with an issue', () {
    expect(v.list(v.string()).safeParse(lists(100000)).issues, hasLength(1));
    expect(v.string().safeParse(maps(100000)).issues, hasLength(1));
  });

  test('the text of a very deep value is cut', () {
    for (Object? value in <Object?>[lists(100000), maps(100000)]) {
      expect(messageOf(value, message: 'Bad'), 'Bad');
      expect(messageOf(value).length, lessThan(1100));
      expect(messageOf(value), endsWith('...'));
    }
  });

  test('a big list or map is cut', () {
    List<Object?> list = List<Object?>.generate(100000, (int i) => i);
    String text = messageOf(list);
    expect(text, startsWith('Bad: [0, 1, 2, '));
    expect(text, endsWith('...'));
    expect(text.length, lessThan(1100));
    expect(messageOf(<String, Object?>{'a': list}).length, lessThan(1100));
  });

  test('a normal value has the text of Dart', () {
    for (Object? value in <Object?>[
      <Object?>[],
      <String, Object?>{},
      <Object?>[
        1,
        null,
        'a',
        <String, Object?>{'b': 1.5, 'c': <Object?>[]},
      ],
      <String, Object?>{
        'a': <Object?>[true],
        'b': null,
      },
      lists(30),
      maps(30),
      12,
      <int>{1, 2},
    ]) {
      expect(messageOf(value), 'Bad: $value');
    }
  });

  test('a long text is not cut', () {
    String text = 'x' * 5000;
    expect(messageOf(text), 'Bad: $text');
  });

  test('no text is made for a value that the message does not show', () {
    _Counted value = _Counted();
    expect(messageOf(value, message: 'Bad'), 'Bad');
    expect(value.calls, 0);
    expect(messageOf(value), 'Bad: counted');
    expect(value.calls, 1);
  });

  test('the cut keeps an emoji whole', () {
    for (int n = 994; n < 1000; n++) {
      String text = messageOf(<Object?>['a' * n + '😀😀']);
      expect(text, isNot(contains('\ufffd')));
      expect(utf8.decode(utf8.encode(text)), text, reason: '$n');
    }
  });

  test('a list that a rule gives is not cut', () {
    List<String> codes = List<String>.generate(300, (int i) => 'code-$i');
    expect(
      MessageResolver().format('One of {codes}, %s', <String, Object?>{
        'value': 1,
        'codes': codes,
        'args': <Object?>[codes],
      }),
      'One of $codes, $codes',
    );
  });
}
