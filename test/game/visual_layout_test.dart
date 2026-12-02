import 'dart:io';
import 'dart:math';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:moba_waffle/data/ingredient_catalog.dart';
import 'package:moba_waffle/domain/models/ingredient.dart';
import 'package:moba_waffle/game/components/order_ticket.dart';
import 'package:moba_waffle/game/layout.dart';
import 'package:moba_waffle/game/paint_utils.dart';
import 'package:moba_waffle/game/topping_painters.dart';
import 'package:moba_waffle/l10n/strings_tr.dart';

import 'test_fonts.dart';

const _frame = Rect.fromLTWH(0, 0, Layout.width, Layout.height);

void main() {
  late bool hasFont;
  setUpAll(() async => hasFont = await loadTestFont());

  group('visual rects', () {
    test('machine, board, bins, sauce shelf, dough, serve, trash, cups never overlap', () {
      final rects = Layout.visualRects().entries.toList();
      for (var i = 0; i < rects.length; i++) {
        final a = rects[i];
        expect(
          _frame.contains(a.value.topLeft) &&
              _frame.contains(a.value.bottomRight),
          isTrue,
          reason: '${a.key} outside the frame',
        );
        for (var j = i + 1; j < rects.length; j++) {
          expect(
            a.value.overlaps(rects[j].value),
            isFalse,
            reason: '${a.key} overlaps ${rects[j].key}',
          );
        }
      }
    });

    test('machine and cutting board have a clear gap', () {
      expect(
        Layout.board.top - Layout.machine.bottom,
        greaterThanOrEqualTo(16),
      );
      expect(Layout.board.bottom, lessThan(Layout.counterFrontY));
      // handle bump of the board (6 px left of its rect) stays clear as well
      expect(Layout.machine.overlaps(Layout.board.inflate(8)), isFalse);
    });

    test('machine sprite content really fills its rect (front view art)', () {
      // 512px art: content bbox x 88..391, y 49..448
      expect(
        Layout.machine.width / Layout.machineArt.width,
        closeTo(303 / 512, 0.01),
      );
      expect(Layout.machine.top, greaterThanOrEqualTo(Layout.counterY));
    });
  });

  group('order bubbles', () {
    // longest possible orders: 4 extras (2 long sauces + 2 long fruit/topping)
    // + the longest drink
    const longest = [
      [
        'beyaz_cikolata_sos',
        'bitter_sos',
        'hindistan_cevizi',
        'damla_cikolata',
      ],
      ['bitter_sos', 'antep_sos', 'yaban_mersini', 'hindistan_cevizi'],
      ['beyaz_cikolata_sos', 'antep_sos', 'damla_cikolata', 'yaban_mersini'],
    ];

    test('3 longest orders: bubbles stay in their column, clear of neighbours and HUD', () {
      if (!hasFont) return;
      final bubbles = <Rect>[];
      for (var i = 0; i < 3; i++) {
        final lay = TicketLayout.of(longest[i], 'cilekli_limonata');
        expect(lay.bodyH, lessThanOrEqualTo(Layout.ticketH), reason: 'slot $i');
        final tap = Layout.ticketRect(i);
        final b = Rect.fromLTWH(
          tap.center.dx - Layout.ticketW / 2,
          tap.bottom - lay.bodyH,
          Layout.ticketW,
          lay.bodyH,
        );
        // inside its own slot column
        expect(b.left, greaterThanOrEqualTo(Layout.slotRect(i).left));
        expect(b.right, lessThanOrEqualTo(Layout.slotRect(i).right));
        bubbles.add(b);
        // text never truncated, never below the readable minimum
        for (final row in lay.rows) {
          expect(row.text.truncated, isFalse, reason: row.id);
          expect(
            row.text.fontSize,
            greaterThanOrEqualTo(Layout.ticketTextMinSize),
            reason: row.id,
          );
        }
        expect(lay.drinkText!.truncated, isFalse);
        expect(
          lay.drinkText!.fontSize,
          greaterThanOrEqualTo(Layout.ticketTextMinSize),
        );
      }
      for (var i = 0; i < 3; i++) {
        final b = bubbles[i];
        expect(
          _frame.contains(b.topLeft) && _frame.contains(b.bottomRight),
          isTrue,
        );
        expect(b.top, greaterThan(Layout.timerHud.bottom));
        expect(b.top, greaterThan(Layout.coinHud.bottom));
        for (var j = 0; j < 3; j++) {
          if (i == j) continue;
          expect(
            b.overlaps(bubbles[j]),
            isFalse,
            reason: 'bubble $i vs bubble $j',
          );
          expect(
            b.overlaps(Layout.customerRect(j)),
            isFalse,
            reason: 'bubble $i vs customer $j',
          );
        }
        // tail (24 px below the bubble) must not touch a neighbour either
        final withTail = Rect.fromLTRB(b.left, b.top, b.right, b.bottom + 24);
        for (var j = 0; j < 3; j++) {
          if (i != j) {
            expect(withTail.overlaps(Layout.customerRect(j)), isFalse);
          }
        }
      }
    });

    test('random orders: bubble content always fits, no truncation', () {
      if (!hasFont) return;
      final rng = Random(5);
      final plain = [
        for (final i in IngredientCatalog.all)
          if (i.category == IngredientCategory.fruit ||
              i.category == IngredientCategory.topping)
            i.id,
      ];
      final sauces = [
        for (final i in IngredientCatalog.all)
          if (i.category == IngredientCategory.sauce) i.id,
      ];
      final drinks = [
        for (final i in IngredientCatalog.all)
          if (i.isDrink) i.id,
      ];
      for (var n = 0; n < 300; n++) {
        final ids = <String>{
          ...(plain.toList()..shuffle(rng)).take(1 + rng.nextInt(3)),
          ...(sauces.toList()..shuffle(rng)).take(rng.nextInt(3)),
        }.take(4).toList();
        final lay = TicketLayout.of(
          ids,
          rng.nextBool() ? drinks[rng.nextInt(drinks.length)] : null,
        );
        expect(lay.bodyH, lessThanOrEqualTo(Layout.ticketH), reason: '$ids');
        for (final r in lay.rows) {
          expect(r.text.truncated, isFalse, reason: r.id);
        }
      }
    });

    test(
      'customers sit under their own bubble and clear of the neighbours',
      () {
        for (var i = 0; i < 3; i++) {
          final c = Layout.customerRect(i);
          expect(c.center.dx, closeTo(Layout.ticketRect(i).center.dx, 0.01));
          expect(c.left, greaterThanOrEqualTo(Layout.slotRect(i).left));
          expect(c.right, lessThanOrEqualTo(Layout.slotRect(i).right));
        }
      },
    );
  });

  group('labels', () {
    test('no ellipsis anywhere in the game drawing code', () {
      for (final e in Directory('lib/game').listSync(recursive: true)) {
        if (e is! File || !e.path.endsWith('.dart')) continue;
        expect(
          e.readAsStringSync().contains('ellipsis'),
          isFalse,
          reason: e.path,
        );
      }
    });

    // (label size, min size, plate max width, plate inner padding) as used by
    // the components: sauce bottle, bin plate, fridge tile, station plate.
    final boxes = <String, (double, double, double)>{
      'sauce': (16, 14, Layout.sauceW - 4 - 12),
      'bin': (18, 14, Layout.binW - 6 - 12),
      'drink': (16, 14, Layout.drinkW - 6 - 12),
      'station': (20, 14, Layout.cayStation.width - 6 - 12),
    };

    test(
      'every catalog name fits its label box on <= 2 lines, never truncated',
      () {
        if (!hasFont) return;
        for (final id in [for (final i in IngredientCatalog.all) i.id]) {
          final name = Tr.ingredientNames[id]!;
          for (final e in boxes.entries) {
            final f = fitLabel(
              name,
              size: e.value.$1,
              minSize: e.value.$2,
              maxWidth: e.value.$3,
              weight: FontWeight.w800,
            );
            expect(f.truncated, isFalse, reason: '$name in ${e.key}');
            expect(
              f.painter.computeLineMetrics().length,
              lessThanOrEqualTo(2),
              reason: '$name in ${e.key}',
            );
            expect(
              f.fontSize,
              greaterThanOrEqualTo(e.value.$2),
              reason: '$name in ${e.key} shrank to ${f.fontSize}',
            );
          }
        }
      },
    );

    test('long names wrap instead of shrinking below the minimum', () {
      if (!hasFont) return;
      final f = fitLabel(
        'Bitter Çikolata Sosu',
        size: 16,
        minSize: 14,
        maxWidth: 104,
        weight: FontWeight.w800,
      );
      expect(f.painter.computeLineMetrics().length, 2);
      expect(f.truncated, isFalse);
    });
  });

  group('toppings', () {
    final plainIds = [
      for (final i in IngredientCatalog.all)
        if (i.category == IngredientCategory.fruit ||
            i.category == IngredientCategory.topping)
          i.id,
    ];

    test(
      'every fruit/topping has a generous, deterministic, in-ellipse layout',
      () {
        for (final id in plainIds) {
          final a = placeToppings([id])[id];
          final b = placeToppings([id])[id];
          expect(a, isNotNull, reason: id);
          expect(a!.length, greaterThanOrEqualTo(14), reason: id);
          for (var i = 0; i < a.length; i++) {
            expect(a[i].pos, b![i].pos, reason: '$id deterministic');
            final dx = (a[i].pos.dx - kWaffleW / 2) / (kWaffleW / 2);
            final dy = (a[i].pos.dy - kWaffleH / 2) / (kWaffleH / 2);
            expect(
              dx * dx + dy * dy,
              lessThanOrEqualTo(1.0),
              reason: '$id inside ellipse',
            );
            expect(
              a[i].size / kWaffleW,
              inInclusiveRange(0.04, 0.17),
              reason: id,
            );
          }
        }
      },
    );

    test(
      'pieces spread over the whole waffle (all four quadrants populated)',
      () {
        for (final id in plainIds) {
          final pts = placeToppings([id])[id]!;
          final q = {
            for (final p in pts)
              (p.pos.dx > kWaffleW / 2 ? 1 : 0) +
                  (p.pos.dy > kWaffleH / 2 ? 2 : 0),
          };
          expect(q.length, 4, reason: id);
        }
      },
    );

    test(
      'three toppings interleave: each keeps most of its pieces unobscured',
      () {
        final ids = ['muz', 'cilek', 'kivi'];
        final placed = placeToppings(ids);
        expect(placed.keys, ids);
        // later toppings are slightly fewer / smaller
        expect(placed['kivi']!.length, lessThan(placed['muz']!.length + 1));
        final all = [for (final id in ids) ...placed[id]!];
        var near = 0;
        for (var i = 0; i < all.length; i++) {
          for (var j = i + 1; j < all.length; j++) {
            if ((all[i].pos - all[j].pos).distance < 0.35 * all[i].size) near++;
          }
        }
        expect(near, lessThan(all.length ~/ 3));
      },
    );

    test('canonical order is stable and every id renders to a picture', () {
      expect(canonicalOrder(['bitter_sos', 'muz', 'su', 'cilek']), [
        'muz',
        'cilek',
        'bitter_sos',
      ]);
      for (final id in [...plainIds, ...kSauceColors.keys]) {
        final pic = toppingPicture(canonicalOrder([id]));
        expect(pic, isNotNull);
      }
      final pic = toppingPicture(
        canonicalOrder(['muz', 'cilek', 'kivi', 'cikolata_sos', 'karamel_sos']),
      );
      expect(pic, isNotNull);
    });
  });
}
