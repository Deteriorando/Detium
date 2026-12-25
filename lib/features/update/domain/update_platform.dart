import 'dart:io';

import 'app_release.dart';

/// Resultado de uma tentativa de aplicar a atualização baixada.
enum UpdateInstallOutcome {
  /// Instalador do sistema foi aberto ou iniciado.
  started,

  /// Arquivo Linux já substituiu o atual; falta reiniciar o app.
  restartRequired,

  /// O sistema não permitiu instalar pacotes (Android).
  permissionDenied,

  /// A instalação não pôde ser aplicada.
  failed,
}

/// Resultado devolvido por [UpdatePlatform.install].
class UpdateInstallResult {
  const UpdateInstallResult(
    this.outcome, {
    this.message,
    this.openReleasePage = false,
  });

  const UpdateInstallResult.started({String? message})
    : this(UpdateInstallOutcome.started, message: message);

  const UpdateInstallResult.restartRequired({String? message})
    : this(UpdateInstallOutcome.restartRequired, message: message);

  const UpdateInstallResult.permissionDenied({String? message})
    : this(UpdateInstallOutcome.permissionDenied, message: message);

  const UpdateInstallResult.failed({
    String? message,
    bool openReleasePage = false,
  }) : this(
         UpdateInstallOutcome.failed,
         message: message,
         openReleasePage: openReleasePage,
       );

  final UpdateInstallOutcome outcome;
  final String? message;

  /// Quando verdadeiro, o app deve abrir a página da release no navegador.
  final bool openReleasePage;
}

/// Contrato de atualização de cada sistema operacional.
abstract class UpdatePlatform {
  /// `true` quando o nome do arquivo da release pertence a esta plataforma.
  bool matches(String assetName);

  /// Pasta onde o download pode ser gravado com segurança.
  Future<Directory> downloadDirectory();

  /// Aplica o arquivo baixado. [file] já foi conferido (tamanho e SHA-256).
  ///
  /// [onStatus] permite informar passos intermediários (ex.: permissão no
  /// Android) sem acoplar a plataforma à interface.
  Future<UpdateInstallResult> install(
    File file,
    AppRelease release, {
    void Function(String message)? onStatus,
  });

  /// Mostra uma notificação do sistema sobre a nova versão.
  Future<void> showNotification(AppRelease release);

  /// Pede confirmação antes de acionar o instalador (Windows).
  bool get requiresInstallConfirmation => false;

  /// Inicia o app atualizado e encerra o processo atual (Linux).
  Future<void> restart() async {
    throw const UpdateUnsupportedException(
      'Reinício automático não disponível nesta plataforma.',
    );
  }
}

/// O download foi cancelado pelo usuário.
class UpdateCancelled implements Exception {
  const UpdateCancelled();
}

/// O arquivo não pôde ser validado com segurança.
class UpdateVerificationException implements Exception {
  const UpdateVerificationException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// A atualização automática não está disponível no ambiente atual.
class UpdateUnsupportedException implements Exception {
  const UpdateUnsupportedException(this.message);

  final String message;

  @override
  String toString() => message;
}
