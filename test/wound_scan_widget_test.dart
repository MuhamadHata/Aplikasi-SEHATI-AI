import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sehati_ai/layar/layar_pindai_luka.dart';

void main() {
  testWidgets('Scan line overlay inside Stack uses Positioned.fill + Align without ParentData error',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: [
              Container(color: Colors.white),
              Positioned.fill(
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                  child: AnimatedBuilder(
                    animation: const AlwaysStoppedAnimation(0.5),
                    builder: (context, child) => Align(
                      alignment: const Alignment(0.0, 0.0),
                      child: Container(height: 2.5, color: Colors.red),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('WoundScanScreen renders cleanly without layout exception',
      (tester) async {
    await tester.pumpWidget(const MaterialApp(home: WoundScanScreen()));
    expect(find.byType(WoundScanScreen), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
