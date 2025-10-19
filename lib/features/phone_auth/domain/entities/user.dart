import 'package:equatable/equatable.dart';

class UserEntity extends Equatable {
  final String? uid;
  final String? phoneNumber;
  // Add other user properties as needed

  const UserEntity({this.uid, this.phoneNumber});

  @override
  List<Object?> get props => [uid, phoneNumber];
}