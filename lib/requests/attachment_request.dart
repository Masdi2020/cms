class AttachmentRequest {
  static String? validateSize(int length) =>
      length > 10 * 1024 * 1024 ? 'Ukuran file maksimal 10 MB.' : null;

  static String contentType(String? extension) =>
      switch (extension?.toLowerCase()) {
        'pdf' => 'application/pdf',
        'png' => 'image/png',
        'jpg' || 'jpeg' => 'image/jpeg',
        _ => throw const FormatException('Format file tidak didukung'),
      };
}
