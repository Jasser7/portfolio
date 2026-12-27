import 'package:flutter_test/flutter_test.dart';
import 'package:workspace_board/main.dart';
void main(){test('logic',(){expect(Logic.isLate('2026-01-01',false,DateTime(2026,1,2)),isTrue);expect(Logic.progress(1,4),0.25);});test('search',(){expect(Logic.search([{'title':'أهلا'}],'أه').length,1);});}
