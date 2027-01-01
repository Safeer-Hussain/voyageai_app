import '../../domain/entities/acclimatization.dart';
import '../../domain/repositories/acclimatization_repository.dart';
import '../datasources/local_storage_datasource.dart';

class AcclimatizationRepositoryImpl implements AcclimatizationRepository {
  final LocalStorageDatasource _datasource;

  AcclimatizationRepositoryImpl(this._datasource);

  @override
  Future<List<AcclimatizationCheckIn>> getCheckInsForTrip(String tripId) async {
    final maps = await _datasource.getAcclimatizationCheckInsForTrip(tripId);
    return maps.map((m) => AcclimatizationCheckIn.fromMap(m)).toList();
  }

  @override
  Future<void> addCheckIn(AcclimatizationCheckIn checkIn) async {
    await _datasource.insertAcclimatizationCheckIn(checkIn.toMap());
  }

  @override
  Future<void> deleteCheckIn(String checkInId) async {
    await _datasource.deleteAcclimatizationCheckIn(checkInId);
  }

  @override
  Future<void> clearCheckInsForTrip(String tripId) async {
    await _datasource.clearAcclimatizationCheckInsForTrip(tripId);
  }
}
