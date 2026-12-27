import 'package:flutter_test/flutter_test.dart';
import 'package:audio_library/main.dart';
void main(){test('logic',(){expect(Logic.fmt(125),'2:05');expect(Logic.nextIndex(2,3,false,0),0);});test('search',(){expect(Logic.search([{'title':'أهلا'}],'أه').length,1);});}
