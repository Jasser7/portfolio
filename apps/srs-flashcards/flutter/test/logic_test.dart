import 'package:flutter_test/flutter_test.dart';
import 'package:srs_flashcards/main.dart';
void main(){test('logic',(){final r=Logic.sm2(2.5,0,0,5);expect(r.interval,1);expect(Logic.sm2(2.5,6,2,0).reps,0);});test('search',(){expect(Logic.search([{'title':'أهلا'}],'أه').length,1);});}
