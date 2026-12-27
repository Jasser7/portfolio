import 'package:flutter_test/flutter_test.dart';
import 'package:offline_trip_map/main.dart';
void main(){test('logic',(){expect(Logic.haversine(30.0444,31.2357,30.0131,31.2089),greaterThan(3));expect(Logic.haversine(30,31,30,31),0);});test('search',(){expect(Logic.search([{'title':'أهلا'}],'أه').length,1);});}
