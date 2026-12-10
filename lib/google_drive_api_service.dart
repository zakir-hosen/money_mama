import 'package:google_sign_in/google_sign_in.dart';
import 'package:googleapis/drive/v3.dart' as drive;
import 'package:http/http.dart' as http;
import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart'; // Added for debugPrint

// Custom HTTP Client that wraps a standard http.Client and adds
// the necessary Authorization headers from GoogleSignInAccount.
class GoogleAuthClient extends http.BaseClient {
  final Map<String, String> _headers;
  final http.Client _client = http.Client();

  GoogleAuthClient(this._headers);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    // Add the authentication headers to every request
    request.headers.addAll(_headers);
    return _client.send(request);
  }

  @override
  void close() {
    _client.close();
    super.close();
  }
}


class GoogleDriveService {
  // Singleton instance
  GoogleDriveService._internal();
  static final GoogleDriveService instance = GoogleDriveService._internal();

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    // Using driveAppdataScope for the hidden, app-specific backup folder.
    scopes: [
      drive.DriveApi.driveAppdataScope,
    ],
  );

  /// Signs in the user and returns an authenticated Drive API instance.
  Future<drive.DriveApi?> getDriveApi() async {
    // Attempt silent sign-in first for better user experience
    GoogleSignInAccount? account = await _googleSignIn.signInSilently();

    // Use the null-aware assignment operator (??=) to prompt the user
    // interactively only if the silent sign-in failed.
    account ??= await _googleSignIn.signIn();

    if (account == null) {
      // DEBUGGING STEP: Log if the user cancels or sign-in fails
      debugPrint('Google Drive Sign-In Failed: User cancelled or sign-in process failed.');
      return null;
    }

    // Get the authentication headers from the signed-in account.
    final authHeaders = await account.authHeaders;

    if (authHeaders == null) {
      // DEBUGGING STEP: Log if the authentication headers could not be retrieved
      debugPrint('Google Drive Auth Error: Failed to retrieve authentication headers.');
      return null;
    }

    // Use the custom client wrapper to attach headers for authentication
    final client = GoogleAuthClient(authHeaders);

    // Create and return the Drive API client
    return drive.DriveApi(client);
  }

  /// Signs out the current Google user.
  Future<void> signOut() => _googleSignIn.signOut();


  // --- Methods used by SembastHelper for backup/restore ---

  /// Uploads data as a file to the hidden AppData folder. If the file exists, it updates it.
  Future<bool> uploadBackup(String fileName, String content) async {
    final driveApi = await getDriveApi();
    if (driveApi == null) return false;

    try {
      final fileContent = utf8.encode(content);

      // Check for existing file
      final fileList = await driveApi.files.list(
        q: "name='$fileName' and trashed=false",
        spaces: 'appDataFolder',
        $fields: 'files(id)',
      );

      final existingFile = fileList.files?.isNotEmpty == true ? fileList.files!.first : null;

      // Note: We need to use drive.Media from googleapis/drive/v3.dart
      final media = drive.Media(
        http.ByteStream.fromBytes(fileContent),
        fileContent.length,
        contentType: 'application/json',
      );

      if (existingFile != null) {
        // Update existing file
        await driveApi.files.update(
          drive.File(),
          existingFile.id!,
          uploadMedia: media,
        );
      } else {
        // Create new file
        final fileMetadata = drive.File();
        fileMetadata.name = fileName;
        fileMetadata.parents = ['appDataFolder'];

        await driveApi.files.create(
          fileMetadata,
          uploadMedia: media,
        );
      }
      return true;
    } catch (e) {
      debugPrint('Google Drive Upload Error: $e');
      return false;
    }
  }

  /// Downloads the content of a backup file from the hidden AppData folder.
  /// Returns null if the file is not found.
  Future<String?> downloadBackup(String fileName) async {
    final driveApi = await getDriveApi();
    if (driveApi == null) return null;

    try {
      // Search for the file
      final fileList = await driveApi.files.list(
        q: "name='$fileName' and trashed=false",
        spaces: 'appDataFolder',
        $fields: 'files(id)',
      );

      if (fileList.files == null || fileList.files!.isEmpty) {
        return null;
      }

      final fileId = fileList.files!.first.id!;

      // Download the file content
      final downloadResponse = await driveApi.files.get(
        fileId,
        downloadOptions: drive.DownloadOptions.fullMedia,
      );

      if (downloadResponse is drive.Media) {
        final fileBytes = await downloadResponse.stream.expand((bytes) => bytes).toList();
        return utf8.decode(fileBytes);
      } else {
        return null;
      }

    } catch (e) {
      debugPrint('Google Drive Download Error: $e');
      return null;
    }
  }
}
