import 'package:equatable/equatable.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../core/services/file_gateway.dart';
import '../../../core/services/image_storage_service.dart';
import '../../../core/utilities/result.dart';
import '../../settings/repository/settings_repository.dart';
import '../../statistics/repository/journey_loader.dart';
import '../services/journey_pdf_builder.dart';

enum ExportStatus { idle, working, done, failure }

class ExportState extends Equatable {
  const ExportState({this.status = ExportStatus.idle, this.options = const ExportOptions(), this.message});
  final ExportStatus status;
  final ExportOptions options;
  final String? message;

  ExportState copyWith({ExportStatus? status, ExportOptions? options, String? message}) =>
      ExportState(status: status ?? this.status, options: options ?? this.options, message: message);

  @override
  List<Object?> get props => [
    status,
    options.includePhotos,
    options.includeJournal,
    options.includeBooks,
    options.includeInProgress,
    message,
  ];
}

/// "Export My Journey": builds the PDF keepsake and hands it to the share sheet.
class ExportCubit extends Cubit<ExportState> {
  ExportCubit(this._loader, this._settings, this._images, this._files, {AssetBundle? bundle})
    : _bundle = bundle ?? rootBundle,
      super(const ExportState());

  final JourneyLoader _loader;
  final SettingsRepository _settings;
  final ImageStorageService _images;
  final FileGateway _files;
  final AssetBundle _bundle;

  void setOptions(ExportOptions options) => emit(state.copyWith(options: options));

  Future<Uint8List> buildPdf() async {
    final fonts = PdfFonts(
      serif: await _bundle.load('assets/fonts/Lora-Regular.ttf'),
      serifBold: await _bundle.load('assets/fonts/Lora-SemiBold.ttf'),
      serifItalic: await _bundle.load('assets/fonts/Lora-Italic.ttf'),
      sans: await _bundle.load('assets/fonts/NunitoSans-Regular.ttf'),
    );
    final builder = JourneyPdfBuilder(fonts: fonts, loadImage: _images.readBytes);
    return builder.build(await _loader.load(), _settings.load(), state.options, DateTime.now());
  }

  Future<Result<void>> export() async {
    emit(state.copyWith(status: ExportStatus.working));
    final result = await guard(() async {
      final bytes = await buildPdf();
      final name = 'my-journey-${DateFormat('yyyy-MM-dd').format(DateTime.now())}.pdf';
      await _files.share(bytes, name, mimeType: 'application/pdf');
    }, fallbackMessage: 'Could not create your PDF. Please try again.');
    emit(
      state.copyWith(
        status: result.isSuccess ? ExportStatus.done : ExportStatus.failure,
        message: result.isSuccess ? 'Your keepsake is ready' : result.errorOrNull,
      ),
    );
    return result;
  }
}
