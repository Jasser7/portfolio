import 'package:flutter_test/flutter_test.dart';
import 'package:file_vault/main.dart';
void main(){test('logic',(){expect(Logic.parts(1000,256),4);expect(Logic.code('abcdef012345',4),'ABCDEF01-4');});test('search',(){expect(Logic.search([{'title':'أهلا'}],'أه').length,1);});}
