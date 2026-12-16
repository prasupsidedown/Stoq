import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stoq/main.dart';

void main() {
  testWidgets('Stoq starts at splash and walks through onboarding to login', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(402, 874));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MyApp());

    expect(find.text('Stok terpantau, distribusi cerdas.'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 1400));
    await tester.pumpAndSettle();
    expect(find.text('Request Produk\nTanpa Ribet'), findsOneWidget);

    await tester.tap(find.text('Lanjut'));
    await tester.pumpAndSettle();
    expect(find.text('Distribusi Terpantau\nReal-Time'), findsOneWidget);

    await tester.drag(find.byType(PageView), const Offset(-300, 0));
    await tester.pumpAndSettle();
    expect(find.text('Approval AI Yang\nCerdas'), findsOneWidget);

    await tester.tap(find.text('Mulai Sekarang'));
    await tester.pumpAndSettle();
    expect(find.text('Stoq'), findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));

    await tester.tap(find.byTooltip('Lihat password'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<EditableText>(find.byType(EditableText).last).obscureText,
      isFalse,
    );

    final supervisor = find.text('Demo Supervisor');
    await tester.ensureVisible(supervisor);
    expect(find.byIcon(Icons.check), findsOneWidget);
    final toko = find.text('Demo Toko');
    await tester.ensureVisible(toko);
    await tester.tap(toko);
    await tester.pumpAndSettle();
    expect(
      find.ancestor(
        of: find.byIcon(Icons.check),
        matching: find.byType(InkWell),
      ),
      findsOneWidget,
    );
    expect(
      tester
          .widget<EditableText>(find.byType(EditableText).first)
          .controller
          .text,
      'toko@stoq.example',
    );
    expect(
      tester.widget<EditableText>(find.byType(EditableText).last).obscureText,
      isTrue,
    );
    final selectedCard = find.ancestor(
      of: toko,
      matching: find.byType(InkWell),
    );
    expect(
      find.descendant(of: selectedCard, matching: find.byIcon(Icons.check)),
      findsOneWidget,
    );
  });
  testWidgets('Onboarding can be skipped on a compact screen', (tester) async {
    await tester.binding.setSurfaceSize(const Size(320, 568));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(const MyApp());
    await tester.pump(const Duration(milliseconds: 1400));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Lewati'));
    await tester.pumpAndSettle();
    expect(find.byType(TextFormField), findsNWidgets(2));
  });
}
