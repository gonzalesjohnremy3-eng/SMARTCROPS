import 'dart:async';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Whether a failed scan call means the AI service cannot answer right now.
///
/// Only then may the app show a preliminary result instead. Anything else, such
/// as a refused photo address, an expired sign-in or a crash in the function, is
/// a real problem: a believable fallback result would hide it.
bool scanFailureMeansUnavailable(Object error) {
  if (error is TimeoutException ||
      error is SocketException ||
      error is http.ClientException) {
    return true;
  }
  if (error is FunctionException) {
    return error.status == 503 || error.status == 429 || error.status == 504;
  }
  return false;
}
