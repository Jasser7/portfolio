import 'package:flutter_test/flutter_test.dart';
import 'package:sketch_notes/main.dart';
void main(){test('logic',(){expect(Logic.clampWidth(99),30);expect(Logic.canUndo(1),isTrue);});test('search',(){expect(Logic.search([{'title':'أهلا'}],'أه').length,1);});}
