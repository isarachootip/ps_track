import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ps_track/presentation/widgets/linkified_text.dart';

void main() {
  testWidgets('tapping a link inside InkWell launches URL without triggering card tap', (
    tester,
  ) async {
    final launched = <Uri>[];
    var cardTapped = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: InkWell(
            onTap: () => cardTapped = true,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: LinkifiedText(
                text: 'https://jhousec.online/th',
                onOpenLink: (uri) async => launched.add(uri),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(LinkifiedText));
    await tester.pumpAndSettle();

    expect(launched, [Uri.parse('https://jhousec.online/th')]);
    expect(cardTapped, isFalse);
  });

  testWidgets('DetectedLinksWrap updates dynamically and opens tapped link chip', (
    tester,
  ) async {
    final controller = TextEditingController();
    addTearDown(controller.dispose);
    final launched = <Uri>[];

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              TextField(controller: controller),
              DetectedLinksWrap(
                controller: controller,
                onOpenLink: (uri) async => launched.add(uri),
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(ActionChip), findsNothing);

    await tester.enterText(
      find.byType(TextField),
      'เปิดเว็บ https://jhousec.online/th ได้เลย',
    );
    await tester.pumpAndSettle();

    expect(find.byType(ActionChip), findsOneWidget);
    await tester.tap(find.byType(ActionChip));
    await tester.pumpAndSettle();

    expect(launched, [Uri.parse('https://jhousec.online/th')]);
  });
}
