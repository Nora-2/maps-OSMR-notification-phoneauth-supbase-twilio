import 'package:dartz/dartz.dart';
import 'package:maps/core/errors/failures.dart';
import 'package:maps/features/phone_auth/domain/entities/user.dart'; // Add dartz for Either

abstract class AuthRepository {
  Future<Either<Failure, String>> verifyPhoneNumber(String phoneNumber);
  Future<Either<Failure, UserEntity>> verifyOtp(String verificationId, String smsCode);
  // Add more auth methods if needed
}