import 'package:flutter_test/flutter_test.dart';
import 'package:moba_waffle/app/progress_store.dart';
import 'package:moba_waffle/l10n/strings_tr.dart';
import 'package:moba_waffle/main.dart';

void main() {
  testWidgets('app shows the title', (tester) async {
    await tester.pumpWidget(MobaWaffleApp(store: ProgressStore()));
    expect(find.text(Tr.appTitle), findsOneWidget);
  });
}
