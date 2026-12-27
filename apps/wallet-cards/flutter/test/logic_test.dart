import 'package:flutter_test/flutter_test.dart';
import 'package:wallet_cards/main.dart';
void main(){test('logic',(){expect(Logic.barWidths('1').length,5);expect(Logic.expiringSoon('2026-01-20',DateTime(2026,1,1)),isTrue);});test('search',(){expect(Logic.search([{'title':'أهلا'}],'أه').length,1);});}
