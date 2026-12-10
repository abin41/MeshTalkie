import 'package:flutter_test/flutter_test.dart';
import 'package:mesh/main.dart';

void main() {
  testWidgets('MeshTalkie redesigned setup screen shows', (tester) async {
    await tester.pumpWidget(const MeshTalkieApp());
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('MeshTalkie'), findsOneWidget);
    expect(find.text('Enter Public Mesh'), findsOneWidget);
    expect(find.text('Public'), findsOneWidget);
    expect(find.text('Host'), findsOneWidget);
    expect(find.text('Join'), findsOneWidget);
  });
}
