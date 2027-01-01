import '../entities/acclimatization.dart';

abstract class AcclimatizationRepository {
  Future<List<AcclimatizationCheckIn>> getCheckInsForTrip(String tripId);
  Future<void> addCheckIn(AcclimatizationCheckIn checkIn);
  Future<void> deleteCheckIn(String checkInId);
  Future<void> clearCheckInsForTrip(String tripId);
}
