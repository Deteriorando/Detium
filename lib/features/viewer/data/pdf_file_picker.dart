import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;

import '../domain/pdf_selection.dart';

/// Abre o seletor de arquivos e valida o PDF escolhido antes de entrar no leitor.
Future<PdfSelectionResult> pickValidatedPdf() async {
  try {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );

    if (result == null) return const PdfSelectionCancelled();
    if (result.files.isEmpty) {
      return const PdfSelectionFailure('Nenhum arquivo foi selecionado.');
    }

    final picked = result.files.single;
    final path = picked.path;
    if (path == null) {
      return const PdfSelectionFailure(
        'Não foi possível acessar o arquivo selecionado.',
      );
    }
    return await validatePdfPath(path, name: picked.name);
  } catch (e) {
    debugPrint('Erro ao selecionar o pdf: $e');
    return const PdfSelectionFailure('Não foi possível abrir o PDF.');
  }
}

/// Verifica se um caminho local aponta para um PDF acessível e não vazio.
Future<PdfSelectionResult> validatePdfPath(String path, {String? name}) async {
  try {
    if (!path.toLowerCase().endsWith('.pdf')) {
      return const PdfSelectionFailure('O arquivo selecionado não é um PDF.');
    }

    final file = File(path);
    if (!await file.exists()) {
      return PdfSelectionFailure('Arquivo não encontrado: $path');
    }
    if (await file.length() == 0) {
      return const PdfSelectionFailure('O arquivo PDF está vazio.');
    }
    return PdfSelectionSuccess(name: name ?? p.basename(path), path: path);
  } catch (e) {
    debugPrint('Erro ao verificar o pdf: $e');
    return const PdfSelectionFailure(
      'Não foi possível acessar o arquivo selecionado.',
    );
  }
}
