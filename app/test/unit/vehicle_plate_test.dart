import 'package:flutter_test/flutter_test.dart';
import 'package:shakti/domain/engines/vehicle_plate.dart';

void main() {
  group('normalize', () {
    test('upper-cases and strips separators', () {
      expect(VehiclePlate.normalize(' ka-01 ab.1234 '), 'KA01AB1234');
      expect(VehiclePlate.normalize(''), '');
      expect(VehiclePlate.normalize('**'), '');
    });
  });

  group('isPlausible', () {
    test('accepts state series plates', () {
      for (final p in [
        'KA 01 AB 1234',
        'ka01ab1234',
        'MH-12-DE-1433',
        'DL 3C AB 1234',
        'TN 7 1234',
        'UP 32 A 0001',
      ]) {
        expect(VehiclePlate.isPlausible(p), isTrue, reason: p);
      }
    });

    test('accepts Bharat series plates', () {
      expect(VehiclePlate.isPlausible('22 BH 1234 AA'), isTrue);
      expect(VehiclePlate.isPlausible('21bh0001a'), isTrue);
    });

    test('rejects partial or malformed plates', () {
      for (final p in [
        '',
        'KA',
        'KA 01 AB 12',
        'KA 01 AB 12345',
        '1234',
        'K1 01 AB 1234',
        '22 BH 123 AA',
        'ABCDEFGH',
      ]) {
        expect(VehiclePlate.isPlausible(p), isFalse, reason: p);
      }
    });
  });

  group('format', () {
    test('groups state and Bharat plates', () {
      expect(VehiclePlate.format('ka01ab1234'), 'KA 01 AB 1234');
      expect(VehiclePlate.format('TN071234'), 'TN 07 1234');
      expect(VehiclePlate.format('22bh1234aa'), '22 BH 1234 AA');
    });

    test('keeps the Delhi category letter with the district', () {
      expect(VehiclePlate.format('DL3CAB1234'), 'DL 3C AB 1234');
      expect(VehiclePlate.format('DL12AB1234'), 'DL 12 AB 1234');
    });

    test('returns unrecognised input normalised', () {
      expect(VehiclePlate.format('abc-xyz'), 'ABCXYZ');
      expect(VehiclePlate.format(''), '');
    });
  });
}
