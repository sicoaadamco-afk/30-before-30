import 'dart:convert';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/services/backup_service.dart';
import '../../../core/services/file_gateway.dart';
import '../../../core/utilities/result.dart';

enum BackupStatus { idle, working, success, failure }

class BackupState extends Equatable {
  const BackupState({this.status = BackupStatus.idle, this.includePhotos = true, this.message});
  final BackupStatus status;
  final bool includePhotos;
  final String? message;

  BackupState copyWith({BackupStatus? status, bool? includePhotos, String? message}) =>
      BackupState(status: status ?? this.status, includePhotos: includePhotos ?? this.includePhotos, message: message);

  @override
  List<Object?> get props => [status, includePhotos, message];
}

class BackupCubit extends Cubit<BackupState> {
  BackupCubit(this._backup, this._files) : super(const BackupState());

  final BackupService _backup;
  final FileGateway _files;

  void setIncludePhotos(bool value) => emit(state.copyWith(includePhotos: value));

  Future<Result<void>> export({bool share = true}) async {
    emit(state.copyWith(status: BackupStatus.working));
    final result = await guard(() async {
      final json = await _backup.createBackupJson(includePhotos: state.includePhotos);
      final bytes = Uint8List.fromList(utf8.encode(json));
      final name = '30before30-backup-${DateFormat('yyyyMMdd-HHmm').format(DateTime.now())}.json';
      final ok = share
          ? await _files.share(bytes, name, mimeType: 'application/json')
          : await _files.saveAs(bytes, name, mimeType: 'application/json');
      if (!ok) throw const AppException('Backup was not saved.');
    }, fallbackMessage: 'Could not create a backup. Please try again.');
    emit(
      state.copyWith(
        status: result.isSuccess ? BackupStatus.success : BackupStatus.failure,
        message: result.isSuccess ? 'Backup created' : result.errorOrNull,
      ),
    );
    return result;
  }

  Future<Result<BackupSummary?>> restore() async {
    emit(state.copyWith(status: BackupStatus.working));
    final result = await guard<BackupSummary?>(() async {
      final bytes = await _files.pick(extensions: const ['json']);
      if (bytes == null) return null;
      return _backup.restore(utf8.decode(bytes));
    }, fallbackMessage: 'Could not restore that backup.');
    final summary = result is Success<BackupSummary?> ? result.value : null;
    emit(
      state.copyWith(
        status: result.isSuccess ? (summary == null ? BackupStatus.idle : BackupStatus.success) : BackupStatus.failure,
        message: result.isSuccess
            ? (summary == null ? null : 'Restored ${summary.rows} records and ${summary.photos} photos')
            : result.errorOrNull,
      ),
    );
    return result;
  }
}
